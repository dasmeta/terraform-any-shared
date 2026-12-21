locals {
  # Keep the original URL for TLS, links and the notification state namespace.
  cronjob_api_hosts = {
    for worker, url in {
      notifications = var.notifications.api_url
      retention     = var.retention.api_url
    } : worker => try(regex("^https://([a-z0-9.-]+)(?::[0-9]{1,5})?/?$", lower(url))[0], "")
  }

  cronjob_api_aliases = {
    for worker, host in local.cronjob_api_hosts : worker => (
      var.cronjob_api_ip != null && length(host) <= 253 && !can(cidrhost("${host}/32", 0)) &&
      alltrue([for label in split(".", host) : can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", label))])
      ? [{ ip = var.cronjob_api_ip, hostnames = [host] }] : []
    )
  }
}
