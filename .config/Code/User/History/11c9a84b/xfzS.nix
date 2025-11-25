final: prev:
let
  libraries =
    with prev.haskellPackages;
    [
      base
	    amazonka
	    amazonka-ec2
	    lens
      http-conduit
      http-client
      http-client-tls
      bytestring
      aeson
      resourcet
      transformers
	    text
	    optparse-applicative
	    amazonka-core
      
    ];
  ckhDiscovery =
    with prev;
    writers.writeHaskellBin "ckhDiscovery" {inherit libraries ;} ''
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE RecordWildCards #-}
{-# LANGUAGE TemplateHaskell #-}
module Main where

import qualified Amazonka as AWS
import Amazonka.Data.Text (fromText)
import qualified Amazonka.EC2 as EC2
import qualified Amazonka.EC2.Lens as EC2
import Amazonka.EC2.Types hiding (main)
import Control.Lens hiding ((.=))
import Control.Lens.Combinators ( _Just )
import Control.Monad.IO.Class (liftIO)
import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Options.Applicative
import Data.Maybe (mapMaybe)
import Data.Bifunctor (first)
import Network.HTTP.Simple
import qualified Data.ByteString.Lazy.Char8 as LBS
import qualified Data.ByteString.Lazy as L
import Data.Aeson
import Text.XML
import qualified Data.Map as Map

generateRemoteServersXML :: [Text] -> Document
generateRemoteServersXML serverIPs =
  let
    replicas = map mkReplica serverIPs
    mkReplica ip = Element "replica" Map.empty
      [ NodeElement $ Element "host" Map.empty [NodeContent ip]
      , NodeElement $ Element "port" Map.empty [NodeContent "9000"]
      ]

    shard = Element "shard" Map.empty $
      [ NodeElement $ Element "internal_replication" Map.empty [NodeContent "true"]
      ] ++ map NodeElement replicas

    clusterLogs = Element "clickhouse-logs" Map.empty
      [NodeElement shard]

    remoteServers = Element "remote_servers" Map.empty
      [NodeElement clusterLogs]

    root = Element "clickhouse" Map.empty
      [NodeElement remoteServers]
  in
    Document (Prologue [] Nothing []) root []
generateKeeperServersXML :: [Text] -> Document
generateKeeperServersXML keeperIPs =
  let
    nodes = zipWith mkNode [1..] keeperIPs
    mkNode index ip = Element "node" (Map.singleton "index" (T.pack $ show index))
      [ NodeElement $ Element "host" Map.empty [NodeContent ip]
      , NodeElement $ Element "port" Map.empty [NodeContent "9181"]
      ]

    zookeeper = Element "zookeeper" Map.empty $
      map NodeElement nodes

    root = Element "clickhouse" Map.empty
      [NodeElement zookeeper]
  in
    Document (Prologue [] Nothing []) root []

discoverInstances ::  IO ([Text], [Text])  -- Returns (serverIPs, keeperIPs)
discoverInstances  = do

  env <- AWS.newEnv AWS.discover
  let metadataServiceUrl = "http://169.254.169.254/latest/meta-data/instance-id"
  let regionUrl = "http://169.254.169.254/latest/meta-data/placement/region"
  request <- parseRequest metadataServiceUrl
  response <- httpLBS request
  let instanceId = LBS.unpack (getResponseBody response)
  putStrLn $ " Current instance ID: " ++ instanceId
  putStrLn $ "Fetching region from: " ++ regionUrl
  request <- parseRequest regionUrl
  regionResponse <- httpLBS request

  let regionText = T.strip $ T.pack $ LBS.unpack (getResponseBody regionResponse)
  putStrLn $ " Current region: " ++ T.unpack regionText
  let awsRegion  = case fromText regionText of
        Left err -> Prelude.error $ "Failed to parse region: " ++ err
        Right region -> region:: AWS.Region

  --get eni id from instance id using amazonka
  putStrLn "Looking up ENI for current instance..."
  let eniRequest = EC2.newDescribeNetworkInterfaces
                  & EC2.describeNetworkInterfaces_filters .~ Just
                    [ EC2.newFilter "attachment.instance-id"
                      & EC2.filter_values .~ Just [T.pack instanceId]
                    ]
  AWS.runResourceT $ do
    eniResponse <- AWS.send env{AWS.region = awsRegion} eniRequest
    let eniId = eniResponse ^.. EC2.describeNetworkInterfacesResponse_networkInterfaces
                  . _Just
                  . traverse
                  . EC2.networkInterface_networkInterfaceId
                  . _Just

    liftIO $ putStrLn $ " Found ENI IDs: " ++ show eniId

    let eniTags =  eniResponse ^.. EC2.describeNetworkInterfacesResponse_networkInterfaces
                   . _Just
                   . traverse
                   . EC2.networkInterface_tagSet
                   . _Just
                   . traverse

    liftIO $ putStrLn $ "Found tags on current ENI: " ++ show (length eniTags) ++ " tags"
    liftIO $ mapM_ (\tag -> putStrLn $ "   Tag: " ++ T.unpack (tag ^. EC2.tag_key) ++ " = " ++ T.unpack (tag ^. EC2.tag_value)) eniTags

    --fetch all enis with same "cluster" tag and server/keeper roles
    let
      clusterTags = filter (\tag -> (tag ^. EC2.tag_key) == "cluster") eniTags
      clusterFilters = map (\tag -> EC2.newFilter ("tag:" <> (tag ^. EC2.tag_key))
                                & EC2.filter_values .~ Just [tag ^. EC2.tag_value]) clusterTags
      roleFilter = EC2.newFilter "tag:role"
                     & EC2.filter_values .~ Just ["server", "keeper"]
      tagFilters = roleFilter : clusterFilters

    liftIO $ putStrLn $ "Searching for ENIs with matching tags... (" ++ show (length tagFilters) ++ " filters)"

    let allEniRequest = EC2.newDescribeNetworkInterfaces
                        & EC2.describeNetworkInterfaces_filters .~ Just tagFilters
    allEniResponse <- AWS.send env{AWS.region = awsRegion} allEniRequest

    let
      allEnis = allEniResponse ^.. EC2.describeNetworkInterfacesResponse_networkInterfaces
                  . _Just
                  . traverse
      tagForServer = EC2.Tag' "role" "server"
      tagForKeeper = EC2.Tag' "role" "keeper"
      serverIPs =
        allEnis ^.. traversed.filteredBy(EC2.networkInterface_tagSet._Just.traversed.only tagForServer). EC2.networkInterface_privateIpAddress._Just
      keeperIPs =
        allEnis ^.. traversed.filteredBy(EC2.networkInterface_tagSet._Just.traversed.only tagForKeeper). EC2.networkInterface_privateIpAddress._Just


    pure (serverIPs, keeperIPs)

main :: IO ()
main =  do
  putStrLn " Starting ENI discovery process"
  (serverIPs, keeperIPs) <- discoverInstances
  putStrLn "Finished Process"
  putStrLn "Server IPs:"
  mapM_ (putStrLn.show  ) serverIPs
  putStrLn "Keeper IPs:"
  mapM_ ( putStrLn.show  ) keeperIPs
  putStrLn $ " Found " ++ show (length serverIPs) ++ " server IPs and " ++ show (length keeperIPs) ++ " keeper IPs."
  let clusterIps = object
        [ "servers" .= [serverIPs]
        , "keepers" .= keeperIPs
        ]
  L.writeFile "/cluster_ips.json" (encode clusterIps)
  putStrLn " Written cluster IPs to /cluster_ips.json"
  let remoteServersDoc = generateRemoteServersXML serverIPs
  Text.XML.writeFile def "/etc/clickhouse-server/config.d/remote_servers.xml" remoteServersDoc
  putStrLn " Written remote servers XML to /etc/clickhouse-server/config.d/remote_servers.xml"

  let keeperServersDoc = generateKeeperServersXML keeperIPs
  Text.XML.writeFile def "/etc/clickhouse-server/config.d/keeper_servers.xml" keeperServersDoc
  putStrLn " Written keeper servers XML to /etc/clickhouse-server/config.d/keeper_servers.xml"

  '';

  in
{
  inherit ckhDiscovery;
}








