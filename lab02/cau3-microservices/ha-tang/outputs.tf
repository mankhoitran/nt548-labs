output "public_ip" {
  description = "IP public cua may chu CI/CD (doi sau moi lan Learner Lab dung va chay lai may)"
  value       = aws_instance.may_cicd.public_ip
}

output "jenkins_url" {
  description = "Giao dien Jenkins"
  value       = "http://${aws_instance.may_cicd.public_ip}:8080"
}

output "sonarqube_url" {
  description = "Giao dien SonarQube"
  value       = "http://${aws_instance.may_cicd.public_ip}:9000"
}

output "ung_dung_url" {
  description = "Ung dung cua hang chay tren k3s (NodePort 30080)"
  value       = "http://${aws_instance.may_cicd.public_ip}:30080"
}

output "ssh_lenh" {
  description = "Lenh SSH vao may chu"
  value       = "ssh -i ~/.ssh/labsuser.pem ubuntu@${aws_instance.may_cicd.public_ip}"
}
