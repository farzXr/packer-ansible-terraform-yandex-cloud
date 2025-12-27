#!/bin/sh

	export YC_TOKEN=$(yc iam create-token)
	export YC_FOLDER_ID=$(yc config get folder-id)
	export YC_CLOUD_ID=$(yc config get cloud-id)
	export YC_SUBNET_ID=$(yc vpc subnet get --name packer-subnet --format json | jq -r '.id')
	export YC_SERVICE_ACCOUNT_PACKER_KEY_FILE=$(pwd)/packer-key.json
	export YC_SERVICE_ACCOUNT_TERRAFORM_KEY_FILE=$(pwd)/terraform-key.json