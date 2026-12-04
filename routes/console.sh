# shellcheck shell=bash
# Scheduled commands, run by ./artisan schedule:run (cron) or ./artisan schedule:work.

schedule inspire everyMinute
schedule queue:retry hourly
