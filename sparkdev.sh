# ~/spark-lab/sparkdev.sh — Spark 4.2 local lab controls (sourced from ~/.bashrc)

SPARK_LAB_HOME="$HOME/opt/spark-4.2.0-bin-hadoop3"
SPARK_LAB="$HOME/spark-lab"
SPARK_JDK="$(ls -d "$HOME"/opt/jdk-21* 2>/dev/null | head -1)"
SPARK_JPS="$SPARK_JDK/bin/jps"
SPARK_MASTER_URL="spark://127.0.0.1:7077"
SPARK_VENV_PY="$SPARK_LAB/.venv/bin/python"

sparkdev-start() {
  "$SPARK_LAB_HOME/sbin/start-master.sh"
  SPARK_WORKER_INSTANCES=2 "$SPARK_LAB_HOME/sbin/start-worker.sh" "$SPARK_MASTER_URL" -c 4 -m 8g
  "$SPARK_LAB_HOME/sbin/start-history-server.sh"
  sleep 1; sparkdev-status
}

sparkdev-stop() {
  "$SPARK_LAB_HOME/sbin/stop-history-server.sh"
  SPARK_WORKER_INSTANCES=2 "$SPARK_LAB_HOME/sbin/stop-worker.sh"
  "$SPARK_LAB_HOME/sbin/stop-master.sh"
}

sparkdev-restart() { sparkdev-stop; sleep 2; sparkdev-start; }

sparkdev-status() {
  echo "-- daemons -------------------------"
  "$SPARK_JPS" | grep -E 'Master|Worker|HistoryServer' || echo "  (none running)"
  echo "-- UIs -----------------------------"
  echo "  master   http://localhost:8080"
  echo "  history  http://localhost:18080"
}

# local[*] python in the lab venv, pinned to JDK 21 (API work)
sparkdev-py() { ( cd "$SPARK_LAB" && JAVA_HOME="$SPARK_JDK" uv run python "$@" ); }

# pyspark REPL against the standalone cluster (execution work)
sparkdev-shell() {
  PYSPARK_PYTHON="$SPARK_VENV_PY" PYSPARK_DRIVER_PYTHON="$SPARK_VENV_PY" \
    "$SPARK_LAB_HOME/bin/pyspark" --master "$SPARK_MASTER_URL" "$@"
}

# spark-sql CLI against the cluster (the SQL half of the dual-write drill)
sparkdev-sql() {
  PYSPARK_PYTHON="$SPARK_VENV_PY" \
    "$SPARK_LAB_HOME/bin/spark-sql" --master "$SPARK_MASTER_URL" "$@"
}

# submit a job to the cluster
sparkdev-submit() { "$SPARK_LAB_HOME/bin/spark-submit" --master "$SPARK_MASTER_URL" "$@"; }

# tail a daemon log:  sparkdev-log master | worker | history
sparkdev-log() { tail -n 40 -f "$SPARK_LAB_HOME"/logs/spark-*"$1"*.out; }
