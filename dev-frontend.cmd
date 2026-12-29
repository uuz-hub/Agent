@echo off
setlocal
cd /d "%~dp0sub_projects\agent-chat-ui"
pnpm dev %*
