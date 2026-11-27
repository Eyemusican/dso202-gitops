# =============================================================================
# File        : charts/tasktracker/templates/_helpers.tpl
# Assignment  : DSO202 Assignment 4 (from Assignment 3, adjusted in Task 1)
# Descriptor  : Unit III 3.2 - Helm named templates
# Purpose     : Named templates shared by every file in templates/. Files whose
#               names begin with "_" are never rendered as objects.
# =============================================================================

{{/* tasktracker.name: the chart name, at most 63 characters. */}}
{{- define "tasktracker.name" -}}
{{- .Chart.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/* tasktracker.chart: "<name>-<version>", for the helm.sh/chart label. */}}
{{- define "tasktracker.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
tasktracker.environment: the environment name. "required" stops rendering
when it is empty, so no object is produced without choosing an environment.
*/}}
{{- define "tasktracker.environment" -}}
{{- required "environment must be set (dev or staging), use environments/<env>/values.yaml" .Values.environment }}
{{- end }}

{{/*
tasktracker.existingSecret: chart contract C3. The name of the Secret that
holds the database credentials. The chart never renders that Secret itself.
*/}}
{{- define "tasktracker.existingSecret" -}}
{{- required "existingSecret must be set, use environments/<env>/values.yaml" .Values.existingSecret }}
{{- end }}

{{/*
tasktracker.selectorLabels: the small, stable set that Services and
Deployments select on. Each template adds its own "tier" label after this.
These must never change, because Deployment.spec.selector is immutable.
*/}}
{{- define "tasktracker.selectorLabels" -}}
app: task-tracker
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/* tasktracker.labels: the full label set for every object. */}}
{{- define "tasktracker.labels" -}}
helm.sh/chart: {{ include "tasktracker.chart" . }}
{{ include "tasktracker.selectorLabels" . }}
app.kubernetes.io/name: {{ include "tasktracker.name" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
dso202/environment: {{ include "tasktracker.environment" . | quote }}
{{- end }}
