variable "project" {
  description = "Nom du projet"
  type        = string
  default     = "portfolio"
}

variable "environment" {
  description = "Environnement (dev, staging, prod)"
  type        = string
}

variable "enable_pitr" {
  description = "Activer la restauration à un instant donné (DynamoDB)"
  type        = bool
  default     = false
}
