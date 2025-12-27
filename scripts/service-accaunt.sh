#!/bin/sh

#packer
yc resource-manager folder add-access-binding <folder-id> \
  --role compute.admin \
  --service-account-name packer-sa

yc resource-manager folder add-access-binding <folder-id> \
  --role vpc.admin \
  --service-account-name packer-sa

yc resource-manager folder add-access-binding <folder-id> \
  --role iam.keyAdmin \
  --service-account-name packer-sa

yc iam key create --service-account-name packer-sa --output packer-key.json

#terraform
yc iam service-account create --name terraform-sa

yc resource-manager folder add-access-binding <folder-id> \
  --role editor \
  --service-account-name terraform-sa

yc iam key create --service-account-name terraform-sa --output terraform-key.json
