data "aws_route53_zone" "workshop" {
  name = "${local.variables.workshop_domain}."
}

# One A record per user, taken from the "url" column of the users CSV
resource "aws_route53_record" "users" {
  for_each = { for u in local.users : u.user => u }

  zone_id = data.aws_route53_zone.workshop.zone_id
  name    = each.value.host
  type    = "A"
  ttl     = 60
  records = [var.ingress_lb.ip]

  lifecycle {
    precondition {
      condition     = endswith(each.value.host, ".${local.variables.workshop_domain}")
      error_message = "User ${each.key}: url \"${each.value.host}\" is not in the workshop domain \"${local.variables.workshop_domain}\" (expected a bare hostname like ${each.key}.${local.variables.workshop_domain}, without scheme or path)."
    }
  }
}

# One wildcard A record per user (*.userX.<domain>), pointing to the IP
# taken from the "ip" column of the users CSV
resource "aws_route53_record" "users_wildcard" {
  for_each = { for u in local.users : u.user => u }

  zone_id = data.aws_route53_zone.workshop.zone_id
  name    = "*.${each.value.host}"
  type    = "A"
  ttl     = 60
  records = [trimspace(local.users_csv_by_name[each.key].ip)]

  lifecycle {
    precondition {
      condition     = can(cidrhost("${trimspace(local.users_csv_by_name[each.key].ip)}/32", 0))
      error_message = "User ${each.key}: \"ip\" column must contain a valid IPv4 address, got \"${trimspace(local.users_csv_by_name[each.key].ip)}\"."
    }
  }
}

# Kubernetes Dashboard
resource "aws_route53_record" "dashboard" {
  zone_id = data.aws_route53_zone.workshop.zone_id
  name    = "dashboard.${local.variables.workshop_domain}"
  type    = "A"
  ttl     = 60
  records = [var.ingress_lb.ip]
}
