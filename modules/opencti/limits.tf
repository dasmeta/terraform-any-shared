locals {
  # Compare Kubernetes quantities in cores or bytes without rewriting the inputs
  # passed to Helm. Decimal suffixes use base 10; binary suffixes use base 1024.
  quantity_pattern = "^(?P<amount>[+]?(?:[0-9]+(?:[.][0-9]*)?|[.][0-9]+))(?P<suffix>Ki|Mi|Gi|Ti|Pi|Ei|[numkMGTPE]|[eE][+-]?[0-9]+|)$"
  decimal_exponents = {
    n  = -9
    u  = -6
    m  = -3
    "" = 0
    k  = 3
    M  = 6
    G  = 9
    T  = 12
    P  = 15
    E  = 18
  }
  binary_exponents = { Ki = 1, Mi = 2, Gi = 3, Ti = 4, Pi = 5, Ei = 6 }

  limit_pairs = merge([
    for component, limits in var.limits : {
      for resource, limit in limits : "${component}.${resource}" => {
        request = lookup(var.requests[component], resource, "")
        limit   = limit
      }
    }
  ]...)

  parsed_limits = {
    for resource, pair in local.limit_pairs : resource => {
      for kind, quantity in pair : kind => try(regex(local.quantity_pattern, quantity), null)
    }
  }

  normalized_limits = {
    for resource, pair in local.parsed_limits : resource => {
      for kind, quantity in pair : kind => try(
        tonumber(format("%se%d", quantity.amount, local.decimal_exponents[quantity.suffix])),
        tonumber(quantity.amount) * pow(1024, local.binary_exponents[quantity.suffix]),
        tonumber("${quantity.amount}${quantity.suffix}"),
        null
      )
    }
  }

  invalid_limits = [
    for resource, pair in local.normalized_limits : resource
    if !try(pair.limit >= pair.request, false)
  ]
}
