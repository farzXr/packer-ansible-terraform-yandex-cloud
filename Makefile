.PHONY: help packer terraform destroy

help:
	@echo "Доступные команды:"
	@echo "  make packer    - Собрать образ с помощью Packer"
	@echo "  make terraform - Развернуть инфраструктуру с помощью Terraform"
	@echo "  make destroy   - Удалить всю инфраструктуру"
	@echo ""
	@echo "Использование:"
	@echo "  1. make packer"
	@echo "  2. make terraform"
	@echo "  3. make destroy  (когда нужно удалить)"

packer:
	@echo "Устанавливаю переменные..."
	@export YC_FOLDER_ID=$$(yc config get folder-id); \
	export YC_SUBNET_ID=$$(yc vpc subnet get --name packer-subnet --format json | jq -r '.id'); \
	export YC_SERVICE_ACCOUNT_KEY_FILE=packer-key.json; \
	echo "Folder ID: $$YC_FOLDER_ID"; \
	echo "Subnet ID: $$YC_SUBNET_ID"; \
	cd packer && \
	packer init . && \
	packer validate ubuntu-nginx-yc.pkr.hcl && \
	packer build ubuntu-nginx-yc.pkr.hcl
	cd ..

terraform:
	@echo "Запуск Terraform..."
	cd terraform \
	export TF_VAR_yc_folder_id=$(yc config get folder-id); \
	export TF_VAR_yc_cloud_id=$(yc config get cloud-id); \
	export TF_VAR_yc_service_account_key_file=terraform-key.json; \
	cd ../terraform && \
	terraform init && \
	terraform plan && \
	terraform apply
	cd ..

destroy:
	cd terraform && \
	@echo "Уничтожение инфраструктуры..." \
	export TF_VAR_yc_folder_id=$(yc config get folder-id); \
	export TF_VAR_yc_cloud_id=$(yc config get cloud-id); \
	export TF_VAR_yc_service_account_key_file=terraform-key.json; \
	terraform destroy -auto-approve && \
	cd ..