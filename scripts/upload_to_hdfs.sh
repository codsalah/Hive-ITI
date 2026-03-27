#!/bin/bash
# Usage: ./upload_to_hdfs.sh [filename] [hdfs_path]

FILE=$1
DEST=$2

if [ -z "$FILE" ] || [ -z "$DEST" ]; then
    echo "Usage: ./upload_to_hdfs.sh [filename] [hdfs_path]"
    exit 1
fi

# Note: /data is mounted inside the containers from the host ./data folder
docker exec namenode hdfs dfs -put "/data/$FILE" "$DEST"
