module "app" {
  source      = "../modules/app"
  project     = "tofu"
  environment = "dev"
}

output "bucket_name" {
  value = module.app.bucket_name
}
