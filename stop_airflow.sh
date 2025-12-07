#!/bin/bash

# Configuration
SESSION="airflow"
AIRFLOW_PORT="8080"
WORKER_PORT="8793"
PID_FILE="$HOME/airflow/airflow-webserver.pid"

echo "--- 🛑 Stopping Airflow Environment ---"

# 1. Kill the Tmux Session
tmux has-session -t $SESSION 2>/dev/null
if [ $? -eq 0 ]; then
    tmux kill-session -t $SESSION
    echo "✅ Tmux session '$SESSION' terminated."
else
    echo "ℹ️  No active tmux session found."
fi

# 2. Force Kill any lingering processes on ports (Just in case tmux missed them)
# Loop through both ports
for PORT in $AIRFLOW_PORT $WORKER_PORT; do
    PID=$(sudo lsof -t -i :$PORT)
    if [ ! -z "$PID" ]; then
        echo "🧹 Cleaning up lingering process on port $PORT (PID: $PID)..."
        sudo kill -9 $PID
    fi
done

# 3. Remove the PID lock file
if [ -f "$PID_FILE" ]; then
    echo "🗑️  Removing PID lock file ($PID_FILE)..."
    rm -f "$PID_FILE"
fi

echo "--- Airflow is completely stopped. ---"
