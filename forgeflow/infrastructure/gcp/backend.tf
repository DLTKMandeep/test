terraform {
  backend "gcs" {
    bucket = "test-tfstate"
    prefix = "gcp"
  }
}
