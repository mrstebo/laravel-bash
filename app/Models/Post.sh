# shellcheck shell=bash
model Post posts
fillable title body status votes
attributes status=draft votes=0
casts votes=integer
hasMany comments Comment post_id
