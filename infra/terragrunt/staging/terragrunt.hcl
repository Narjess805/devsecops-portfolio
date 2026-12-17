include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../modules/app"
}

inputs = {
  project     = "tg"
  environment = "staging"
  enable_pitr = false
}
