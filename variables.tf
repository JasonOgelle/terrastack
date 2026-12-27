variable "external_port" {
  description = "Host port used to access the NGINX web server"
  type        = number
  default     = 8780
  nullable    = false

  validation {
    condition = (
      var.external_port >= 1024 &&
      var.external_port <= 65535 &&
      var.external_port == floor(var.external_port)
    )

    error_message = "The external port must be a whole number between 1024 and 65535."
  }
}