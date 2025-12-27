#!/bin/sh

yc vpc network create --name packer-network
yc vpc subnet create --name packer-subnet --zone ru-central1-a --range 192.168.100.0/24 --network-name packer-network