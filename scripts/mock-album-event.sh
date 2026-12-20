#!/bin/bash

ALBUM_ID=$1
TITLE=$2
ARTIST=$3
GENRE="Rock"


if [ -z "$ALBUM_ID" ]; then ALBUM_ID=999; fi
if [ -z "$TITLE" ]; then TITLE="MockAlbum_999"; fi
if [ -z "$ARTIST" ]; then ARTIST="MockArtist_999"; fi

JSON="{\"id\":$ALBUM_ID,\"titolo\":\"$TITLE\",\"artista\":\"$ARTIST\",\"generi\":[\"$GENRE\"]}"

echo "🧪 Injecting Mock AlbumCreatedEvent into Kafka: $JSON"


kubectl run --rm -i --image=edenhill/kcat:1.7.1 kcat-producer-$RANDOM --restart=Never -- \
  kcat -b kafka.kafka.svc.cluster.local:9092 -t albums -P \
  -H "__TypeId__=asw.bettermusic.common.events.AlbumCreatedEvent" \
  <<EOF
$JSON
EOF

echo "✅ Event injected."
