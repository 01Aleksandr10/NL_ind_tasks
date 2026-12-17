(require '[clojure.edn :as edn])

(defn partition-optimal [values k]
  (let [n (count values)
        prefix (vec (reductions + 0 values))
        costs (make-array Long/TYPE (inc k) (inc n))
        paths (make-array Object (inc k) (inc n))
        inf Long/MAX_VALUE]
    (doseq [g (range (inc k)) i (range (inc n))] (aset-long (aget costs g) i inf))
    (aset-long (aget costs 0) 0 0)
    (aset (aget paths 0) 0 [])
    (doseq [g (range 1 (inc k)) i (range g (inc n)) j (range (dec g) i)]
      (let [previous (aget costs (dec g) j)]
        (when (not= previous inf)
          (let [s (- (prefix i) (prefix j)) candidate (+ previous (* s s))
                cuts (conj (aget paths (dec g) j) i)
                old (aget costs g i) old-cuts (aget paths g i)]
            (when (or (< candidate old) (and (= candidate old) (neg? (compare cuts old-cuts))))
              (aset-long (aget costs g) i candidate)
              (aset (aget paths g) i cuts))))))
    {:cost (aget costs k n) :ends (aget paths k n)}))

(try
  (when (not= 1 (count *command-line-args*)) (throw (Exception. "Usage: main.clj INPUT.edn")))
  (let [data (edn/read-string (slurp (first *command-line-args*)))
        values (:values data) k (:k data)]
    (when-not (and (vector? values) (<= 1 (count values) 200)
                   (every? #(and (integer? %) (<= 0 %)) values)
                   (<= (reduce +' 0 values) 1000000)
                   (integer? k) (<= 1 k (count values)))
      (throw (Exception. "Require 1..200 nonnegative integers, sum <= 1000000, 1 <= K <= N")))
    (let [values (mapv long values) {:keys [cost ends]} (partition-optimal values k)]
      (println "Cost:" cost)
      (println "Group ends (exclusive):" ends)
      (doseq [[a b] (partition 2 1 (cons 0 ends))] (println (subvec values a b)))))
  (catch Exception e (binding [*out* *err*] (println "ERROR:" (.getMessage e))) (System/exit 1)))
