# =============================================================================
# MÓDULO: monitoring
# Cria Application Insights, Log Analytics e Alertas automáticos
# =============================================================================

# ─── Log Analytics Workspace ──────────────────────────────────────────────────
# Repositório central de todos os logs
resource "azurerm_log_analytics_workspace" "main" {
  name                = "law-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.environment == "prod" ? 90 : 30

  tags = var.tags
}

# ─── Application Insights ─────────────────────────────────────────────────────
# Monitorização da aplicação: requests, erros, performance, dependências
resource "azurerm_application_insights" "main" {
  name                = "appi-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  workspace_id        = azurerm_log_analytics_workspace.main.id
  application_type    = "web"

  # Amostrar apenas 30% dos requests em prod para reduzir custos
  sampling_percentage = var.environment == "prod" ? 30 : 100

  tags = var.tags
}

# ─── Action Group — Quem recebe os alertas ────────────────────────────────────
resource "azurerm_monitor_action_group" "main" {
  name                = "ag-${var.project}-${var.environment}"
  resource_group_name = var.resource_group_name
  short_name          = "${var.environment}alerts"

  # Email para a equipa de operações
  dynamic "email_receiver" {
    for_each = var.alert_email_receivers
    content {
      name                    = email_receiver.value.name
      email_address           = email_receiver.value.email
      use_common_alert_schema = true
    }
  }

  tags = var.tags
}

# ─── Alerta: Taxa de Erros elevada ────────────────────────────────────────────
resource "azurerm_monitor_metric_alert" "high_error_rate" {
  name                = "alert-high-error-rate-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [var.app_service_id]
  description         = "Alerta quando a taxa de erros HTTP 5xx supera 5%"
  severity            = var.environment == "prod" ? 1 : 3   # 0=Critical, 1=Error, 3=Info

  criteria {
    metric_namespace = "Microsoft.Web/sites"
    metric_name      = "Http5xx"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = var.environment == "prod" ? 10 : 50
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  frequency   = "PT5M"    # Avaliar a cada 5 minutos
  window_size = "PT15M"   # Janela de 15 minutos
}

# ─── Alerta: Tempo de resposta elevado ────────────────────────────────────────
resource "azurerm_monitor_metric_alert" "high_response_time" {
  name                = "alert-high-response-time-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [var.app_service_id]
  description         = "Alerta quando o tempo médio de resposta supera 3 segundos"
  severity            = 2

  criteria {
    metric_namespace = "Microsoft.Web/sites"
    metric_name      = "AverageResponseTime"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 3   # segundos
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  frequency   = "PT5M"
  window_size = "PT15M"
}

# ─── Alerta: CPU do App Service elevada ───────────────────────────────────────
resource "azurerm_monitor_metric_alert" "high_cpu" {
  name                = "alert-high-cpu-${var.environment}"
  resource_group_name = var.resource_group_name
  scopes              = [var.app_service_plan_id]
  description         = "Alerta quando CPU média supera 80% — considerar escalar"
  severity            = 2

  criteria {
    metric_namespace = "Microsoft.Web/serverfarms"
    metric_name      = "CpuPercentage"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  frequency   = "PT5M"
  window_size = "PT30M"
}
