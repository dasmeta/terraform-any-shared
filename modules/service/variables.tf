variable "name" {
  type        = string
  description = "Service names"
}

variable "namespace" {
  type        = string
  description = "Namespace"
}

variable "helm_values" {
  type        = any
  description = "Values which is overwrite chart defaults"
}

variable "chart" {
  type        = string
  default     = "base"
  description = "The name of the Helm chart to deploy."
}

variable "repository" {
  type        = string
  default     = "https://dasmeta.github.io/helm/"
  description = "The URL of the Helm chart repository."
}

variable "chart_version" {
  type        = string
  default     = null
  description = "Exact version of the selected Helm chart. Leave null to use the Helm provider's version selection."

  validation {
    condition = var.chart_version == null ? true : can(regex(
      "^v?(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\\.[0-9A-Za-z-]+)*)?(\\+[0-9A-Za-z-]+(\\.[0-9A-Za-z-]+)*)?$",
      var.chart_version
    ))
    error_message = "Specify an exact chart version such as 1.2.3, or leave chart_version unset."
  }
}
