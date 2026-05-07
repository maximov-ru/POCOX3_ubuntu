#!/bin/bash
exec -a poco-router /usr/bin/webapp-container \
    --app-id=poco-router \
    --webappUrlPatterns=http://127.0.0.1:8790/* \
    --store-session-cookies \
    http://127.0.0.1:8790/
