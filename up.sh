#!/bin/bash

# Start the docker compose project in detached mode, waiting until services are running before continuing script execution.
docker compose up --wait -d

# Run Zellij with the layout defined in `zellij.kdl`
zellij --layout zellij.kdl

clear

#Stop docker compose after Zellij exits
docker compose stop