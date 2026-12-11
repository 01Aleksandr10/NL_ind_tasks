module Main where
import Control.Concurrent
import Control.DeepSeq (force)
import Control.Exception
import Control.Monad
import Data.Char (isAsciiLower)
import Data.List (foldl',sort)
import Data.Time.Clock
import System.Environment
import System.Exit
import System.IO
import Text.Read (readMaybe)

levenshtein :: String -> String -> Int
levenshtein x y = last (foldl' row [0..length y] x)
  where row previous c = scanl step (head previous+1) (zip3 y previous (tail previous))
          where step left (d,diagonal,up) = minimum [left+1,up+1,diagonal+if c==d then 0 else 1]

readStrict :: FilePath -> IO String
readStrict path=withFile path ReadMode $ \h -> hSetEncoding h utf8 >> hGetContents h >>= evaluate . force
rank :: String -> [String] -> [(Int,String)]
rank word=sort . map (\s->(levenshtein word s,s))

parallelRank :: Int -> String -> [String] -> IO [(Int,String)]
parallelRank workers word dictionary = do
  let n=max 1 (min workers (length dictionary))
      chunks=[[s|(i,s)<-zip [0::Int ..] dictionary,i `mod` n==j]|j<-[0..n-1]]
  signals<-forM chunks $ \chunk -> do
    signal<-newEmptyMVar
    _<-forkFinally (evaluate (force (rank word chunk))) (putMVar signal)
    pure signal
  parts<-mapM takeMVar signals >>= mapM (either throwIO pure)
  evaluate (force (sort (concat parts)))

positive :: String -> IO Int
positive s=case readMaybe s of Just n|n>0&&n<=20000->pure n;_->fail "Expected integer 1..20000"
mainAction :: IO ()
mainAction=do
  args<-getArgs
  (path,word,k,n)<-case args of
    [p,w,ks,ns]->do
      a<-positive ks
      b<-positive ns
      pure(p,w,a,b)
    _->fail "Usage: program DICTIONARY WORD K THREADS"
  unless (length word<=64&&all isAsciiLower word) (fail "Word must contain lowercase ASCII letters, max 64")
  dictionary<-filter (not.null) . lines <$> readStrict path
  unless(length dictionary<=20000&&all (\s->length s<=64&&all isAsciiLower s) dictionary)(fail "Invalid dictionary")
  start<-getCurrentTime;baseline<-evaluate(force(rank word dictionary));mid<-getCurrentTime
  result<-parallelRank n word dictionary;end<-getCurrentTime
  unless(result==baseline)(fail "Parallel mismatch")
  mapM_ (\(distance,s)->putStrLn(s++"\t"++show distance)) (take k result)
  putStrLn("Matches: "++show(min k(length dictionary))++"; equal to sequential: true")
  putStrLn("Sequential: "++show(diffUTCTime mid start)++"; parallel: "++show(diffUTCTime end mid))
main :: IO ()
main=mainAction `catch` handler
  where handler :: SomeException -> IO ()
        handler e=hPutStrLn stderr ("ERROR: "++displayException e)>>exitFailure
