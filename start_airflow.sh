#!/bin/bash

# Configuration
SESSION="airflow"
AIRFLOW_PORT="8080"
WORKER_PORT="8793"  # The port causing your current error
PID_FILE="$HOME/airflow/airflow-webserver.pid" # The stale file location
AIRFLOW_URL="http://localhost:$AIRFLOW_PORT"

# --- CHECK IF SESSION IS ALREADY RUNNING ---
tmux has-session -t $SESSION 2>/dev/null

if [ $? -eq 0 ]; then
    echo "⚠️  Airflow is already running in tmux session '$SESSION'."
    echo "Attempting to attach now..."
    tmux attach -t $SESSION
    exit 0
fi

echo "--- 🧹 Cleaning up previous instances ---"

# 1. Kill Process on Webserver Port (8080)
PID_WEB=$(sudo lsof -t -i :$AIRFLOW_PORT)
if [ ! -z "$PID_WEB" ]; then
    echo "🚨 Killing process on port $AIRFLOW_PORT (PID: $PID_WEB)..."
    sudo kill -9 $PID_WEB
fi

# 2. Kill Process on Worker Port (8793) - THIS FIXES YOUR SPECIFIC ERROR
PID_WORKER=$(sudo lsof -t -i :$WORKER_PORT)
if [ ! -z "$PID_WORKER" ]; then
    echo "🚨 Killing process on port $WORKER_PORT (PID: $PID_WORKER)..."
    sudo kill -9 $PID_WORKER
fi

# 3. Remove Stale PID File - THIS FIXES THE "ALREADY RUNNING" ERROR
if [ -f "$PID_FILE" ]; then
    echo "🗑️  Removing stale PID file at $PID_FILE..."
    rm -f "$PID_FILE"
fi

# Sleep to ensure ports are freed
sleep 2

# --- START AIRFLOW SERVICES IN TMUX ---
echo "--- 🚀 Starting Airflow ---"
tmux new-session -d -s $SESSION -n 'Airflow'

# Pane 0: Webserver
tmux send-keys -t $SESSION:0.0 "source airflow_venv/bin/activate" C-m
tmux send-keys -t $SESSION:0.0 "airflow webserver" C-m

# Split for Scheduler
tmux split-window -h -t $SESSION:0

# Pane 1: Scheduler
tmux send-keys -t $SESSION:0.1 "source airflow_venv/bin/activate" C-m
tmux send-keys -t $SESSION:0.1 "airflow scheduler" C-m

echo "✅ Airflow services started."

# --- OPEN BROWSER ---
echo "⏳ Waiting 8 seconds for webserver to initialize..."
sleep 8

echo "🌐 Opening browser to $AIRFLOW_URL"

# Check if running in WSL (Windows Subsystem for Linux)
if grep -qi "microsoft" /proc/version; then
    # Use Windows command to open default browser
    cmd.exe /C start "$AIRFLOW_URL" 2>/dev/null
else
    # Standard Linux fallback
    xdg-open "$AIRFLOW_URL" &
fi

echo "To check the logs later, run: tmux attach -t $SESSION"
