variable "namespace" {
  type        = string
  description = "Existing dedicated namespace where the OpenCTI release and Secrets reside."

  validation {
    condition     = length(var.namespace) <= 63 && can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?$", var.namespace))
    error_message = "The namespace must be a Kubernetes DNS label."
  }
}

variable "storage_class" {
  type        = string
  description = "Storage class for all five primary volumes."

  validation {
    condition     = trimspace(var.storage_class) != "" && var.storage_class != "-"
    error_message = "Supply an explicit storage class name."
  }
}

variable "access" {
  description = "OpenCTI URL and initial administrator identity."
  type = object({
    base_url    = optional(string, "http://localhost:18080") # URL used in generated links.
    admin_email = optional(string, "admin@opencti.invalid")  # Initial administrator email.
  })
  default = {}
}

variable "secrets" {
  description = "Names of existing Secrets in the release namespace. See README for keys."
  type = object({
    platform          = string # Admin password and UUID token, encryption key, and health key.
    rustfs            = string # Dedicated RustFS access and secret key.
    rabbitmq_password = string # RabbitMQ password only.
    rabbitmq_cookie   = string # RabbitMQ Erlang cookie only.
    dragonfly         = string # Dragonfly password.
    search_app        = string # Scoped OpenSearch application username and password.
    search_tls        = string # OpenSearch server certificate, private key, and CA.
    search_ca         = string # CA-only trust bundle mounted in OpenCTI.
    search_security   = string # Complete native OpenSearch security YAML files.
  })

  validation {
    condition = alltrue([
      for name in values(var.secrets) :
      length(name) <= 253 && can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*$", name))
    ]) && length(distinct(values(var.secrets))) == length(values(var.secrets))
    error_message = "Supply a distinct Kubernetes Secret name for each purpose."
  }
}

variable "search_identity" {
  description = "Distinguished names for OpenSearch transport and security administration."
  type = object({
    node_dn  = string # Subject DN of the server certificate.
    admin_dn = string # Subject DN of a separate OpenSearch security administrator certificate.
  })

  validation {
    condition     = alltrue([for dn in values(var.search_identity) : trimspace(dn) != ""]) && var.search_identity.node_dn != var.search_identity.admin_dn
    error_message = "Supply distinct, nonempty node and administrator distinguished names."
  }
}

variable "requests" {
  description = "Override CPU and memory requests per component using Kubernetes quantities."
  type = object({
    platform   = optional(map(string), { cpu = "2", memory = "8Gi" })   # OpenCTI platform container.
    worker     = optional(map(string), { cpu = "1", memory = "128Mi" }) # OpenCTI worker container.
    opensearch = optional(map(string), { cpu = "2", memory = "8Gi" })   # OpenSearch container.
    rustfs     = optional(map(string), { cpu = "1", memory = "128Mi" }) # RustFS container.
    rabbitmq   = optional(map(string), { cpu = "1", memory = "512Mi" }) # RabbitMQ container.
    dragonfly  = optional(map(string), { cpu = "1", memory = "1Gi" })   # Dragonfly container.
  })
  default = {}

  validation {
    condition = alltrue([
      for request in values(var.requests) :
      toset(keys(request)) == toset(["cpu", "memory"]) && alltrue([for quantity in values(request) : trimspace(quantity) != ""])
    ])
    error_message = "Each resource request must include CPU and memory."
  }

  validation {
    condition = try(
      tonumber(regex("^([0-9]+(?:[.][0-9]+)?)Gi$", var.requests.opensearch.memory)[0]) >= 8,
      tonumber(regex("^([0-9]+(?:[.][0-9]+)?)Mi$", var.requests.opensearch.memory)[0]) >= 8192,
      false
    )
    error_message = "OpenSearch requires at least 8Gi of memory, expressed in Gi or Mi, for its 4Gi JVM heap."
  }
}

variable "limits" {
  description = "Optional container CPU and memory limits by component. Each limit must accommodate its request."
  type = object({
    platform   = optional(map(string), {}) # OpenCTI platform container.
    worker     = optional(map(string), {}) # OpenCTI worker container.
    opensearch = optional(map(string), {}) # OpenSearch container.
    rustfs     = optional(map(string), {}) # RustFS container.
    rabbitmq   = optional(map(string), {}) # RabbitMQ container.
    dragonfly  = optional(map(string), {}) # Dragonfly container.
  })
  default = {}

  validation {
    condition = alltrue(flatten([
      for limits in values(var.limits) : [
        for resource, quantity in limits :
        contains(["cpu", "memory"], resource) && trimspace(quantity) != ""
      ]
    ]))
    error_message = "Limits may contain nonempty Kubernetes CPU and memory quantities only."
  }
}

variable "storage" {
  description = "Requested capacity of the primary persistent volumes."
  type = object({
    opensearch  = optional(string, "20Gi") # OpenSearch indices.
    rustfs_data = optional(string, "16Gi") # RustFS objects and attachments.
    rustfs_logs = optional(string, "10Gi") # RustFS logs.
    rabbitmq    = optional(string, "10Gi") # RabbitMQ state.
    dragonfly   = optional(string, "16Gi") # Dragonfly local persistence files.
  })
  default = {}

  validation {
    condition     = alltrue([for size in values(var.storage) : trimspace(size) != ""])
    error_message = "Each persistent volume must have a storage request."
  }
}
