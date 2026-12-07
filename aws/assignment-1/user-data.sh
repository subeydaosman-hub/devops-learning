#!/bin/bash
set -e
dnf install -y httpd
printf '%s\n' '<h1>Assignment 1 - Public EC2</h1>' > /var/www/html/index.html
systemctl enable --now httpd
