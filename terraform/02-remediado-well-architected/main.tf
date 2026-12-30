terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

variable "org_id" {
  description = "ID numérico da Organização GCP"
  type        = string
}

variable "billing_account" {
  description = "ID da conta de faturamento (ex: 01XXXX-XXXXXX-XXXXXX)"
  type        = string
}

variable "region" {
  description = "Região padrão dos recursos"
  type        = string
  default     = "us-central1"
}

provider "google" {
  region = var.region
}

resource "random_id" "sufixo" {
  byte_length = 2
}

# 1. Projeto com Labels de Governança / FinOps
resource "google_project" "varejoapex" {
  name            = "VarejoApex Lab"
  project_id      = "varejoapex-lab-${random_id.sufixo.hex}"
  org_id          = var.org_id
  billing_account = var.billing_account

  labels = {
    ambiente     = "lab"
    cliente      = "varejoapex"
    gerenciado   = "terraform"
    centro_custo = "ms-estudos"
  }
}

resource "google_project_service" "apis" {
  for_each = toset([
    "compute.googleapis.com",
    "cloudasset.googleapis.com",
    "iam.googleapis.com",
    "storage.googleapis.com",
    "iap.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "serviceusage.googleapis.com"
  ])
  project            = google_project.varejoapex.project_id
  service            = each.key
  disable_on_destroy = false
}

# 2. Rede e Firewall SEGURO (Acesso SSH apenas via IAP)
resource "google_compute_network" "vpc_legada" {
  name                    = "vpc-varejoapex-legada"
  project                 = google_project.varejoapex.project_id
  auto_create_subnetworks = false
  depends_on              = [google_project_service.apis]
}

resource "google_compute_subnetwork" "subnet_prod" {
  name                     = "subnet-prod-us"
  project                  = google_project.varejoapex.project_id
  ip_cidr_range            = "10.10.0.0/24"
  region                   = var.region
  network                  = google_compute_network.vpc_legada.id
  private_ip_google_access = true
}

resource "google_compute_firewall" "allow_ssh_iap" {
  name    = "allow-ssh-iap-interno"
  project = google_project.varejoapex.project_id
  network = google_compute_network.vpc_legada.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  # Range oficial do Identity-Aware Proxy (IAP) do Google Cloud
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["ssh-iap"]
}

# 3. VM e2-micro (Free Tier) 100% PRIVADA (Sem IP Público)
resource "google_compute_instance" "vm_web" {
  name         = "vm-app-legada-01"
  project      = google_project.varejoapex.project_id
  machine_type = "e2-micro"
  zone         = "${var.region}-a"
  tags         = ["ssh-iap"]

  labels = {
    ambiente = "lab"
    cliente  = "varejoapex"
  }

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 10
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet_prod.id
  }
}

# 4. Bucket com Uniform Access + Regra de Lifecycle (FinOps)
resource "google_storage_bucket" "bucket_dados" {
  name                        = "varejoapex-backup-${random_id.sufixo.hex}"
  project                     = google_project.varejoapex.project_id
  location                    = "US-CENTRAL1"
  force_destroy               = true
  uniform_bucket_level_access = true
  depends_on                  = [google_project_service.apis]

  labels = {
    ambiente = "lab"
    cliente  = "varejoapex"
  }

  lifecycle_rule {
    condition {
      age = 30
    }
    action {
      type          = "SetStorageClass"
      storage_class = "NEARLINE"
    }
  }

  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type = "Delete"
    }
  }
}

# 5. Service Account com Menor Privilégio (Sem roles/editor)
resource "google_service_account" "sa_app" {
  account_id   = "sa-app-legada"
  display_name = "Service Account da App (Menor Privilegio)"
  project      = google_project.varejoapex.project_id
  depends_on   = [google_project_service.apis]
}

resource "google_storage_bucket_iam_member" "sa_app_bucket_viewer" {
  bucket = google_storage_bucket.bucket_dados.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.sa_app.email}"
}

output "project_id_criado" {
  value = google_project.varejoapex.project_id
}

output "ip_privado_vm" {
  value = google_compute_instance.vm_web.network_interface[0].network_ip
}
