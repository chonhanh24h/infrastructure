output "alb_controller_role_arn"       { value = aws_iam_role.alb_controller.arn }
output "post_service_role_arn"          { value = aws_iam_role.post_service.arn }
output "notification_service_role_arn"  { value = aws_iam_role.notification_service.arn }
output "loki_role_arn"                  { value = aws_iam_role.loki.arn }
output "auth_service_role_arn"          { value = aws_iam_role.auth_service.arn }
output "user_service_role_arn"          { value = aws_iam_role.user_service.arn }
output "core_service_role_arn"          { value = aws_iam_role.core_service.arn }
output "github_actions_ecr_push_role_arn" { value = aws_iam_role.github_actions_ecr_push.arn }
