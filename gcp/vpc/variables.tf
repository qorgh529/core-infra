variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "asia-northeast3"
}

variable "app_subnet_cidr" {
  description = "Primary CIDR block for GKE/app subnet (provided via tfvars, never hardcoded)"
  type        = string
}

variable "gke_pods_cidr" {
  description = "Secondary CIDR range for GKE pods"
  type        = string
}

variable "gke_services_cidr" {
  description = "Secondary CIDR range for GKE services"
  type        = string
}

variable "psa_cidr" {
  description = "Reserved CIDR range for Private Services Access (Cloud SQL)"
  type        = string
}

variable "gcp_zone" {
  description = "GCP zone for the private management VM"
  type        = string
  default     = "asia-northeast3-a"
}

variable "enable_mgmt_vm" {
  description = "Whether to provision the private IAP-only management VM"
  type        = bool
  default     = true
}

variable "mgmt_vm_machine_type" {
  description = "Machine type for the private management VM"
  type        = string
  default     = "e2-micro"
}

variable "mgmt_vm_desired_status" {
  description = "Desired power state for management VM (TERMINATED during normal operation to save cost)"
  type        = string
  default     = "TERMINATED"

  validation {
    condition     = contains(["RUNNING", "TERMINATED"], var.mgmt_vm_desired_status)
    error_message = "mgmt_vm_desired_status must be RUNNING or TERMINATED."
  }
}
