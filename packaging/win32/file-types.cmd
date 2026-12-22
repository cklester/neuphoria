@echo off
rem Lets Windows open .neu, .ex and .exw programs with this folder's Neuphoria,
rem when they are double-clicked.
rem
rem   file-types            .neu, and .ex and .exw if no other program has them
rem   file-types /force     .ex and .exw too, even if another program has them
rem   file-types /remove    undo it
rem
rem It changes settings only for you, and needs no administrator.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\file-types.ps1" %*
