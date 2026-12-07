
resource "kubernetes_manifest" "argocd_project" {
  manifest = yamldecode(file("${path.module}/../../argocd/project.yaml"))

  depends_on = [helm_release.argocd]
}

resource "kubernetes_manifest" "argocd_app_api" {
  manifest = yamldecode(file("${path.module}/../../argocd/api-app.yaml"))

  depends_on = [kubernetes_manifest.argocd_project]
}