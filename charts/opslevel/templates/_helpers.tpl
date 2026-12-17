{{/*
global.imagePullSecrets names pull secrets managed outside the chart and wins over
dockerconfigjson, which makes the chart render its own opslevel-pull-secret.
Same [{name: ...}] shape the Replicated subchart reads from this value.
*/}}
{{- define "opslevel.pullSecrets" -}}
      {{- if .Values.global.imagePullSecrets }}
      imagePullSecrets:
        {{- toYaml .Values.global.imagePullSecrets | nindent 8 }}
      {{- else if (.Values.global.dockerconfigjson | default (.Values.global.replicated).dockerconfigjson | default false ) }}
      imagePullSecrets:
        - name: opslevel-pull-secret
      {{- end }}
{{- end }}

{{- define "global.nodeSelector" -}}
      {{- if .Values.global.nodeSelector }}
      nodeSelector:
        kubernetes.io/os: '{{ .Values.global.nodeSelector }}'
      {{- end }}
{{- end }}

{{- define "opslevel.integration.secrets" -}}
{{- if .Values.integrations.aws.enabled }}
            - secretRef:
                name: '{{ .Values.integrations.aws.secret.name }}'
{{- end }}
{{- if .Values.integrations.azureDevOps.enabled }}
            - secretRef:
                name: '{{ .Values.integrations.azureDevOps.secret.name }}'
{{- end }}
{{- if .Values.integrations.bitbucket.enabled }}
            - secretRef:
                name: '{{ .Values.integrations.bitbucket.secret.name }}'
{{- end }}
{{- if .Values.integrations.github.enabled }}
            - secretRef:
                name: '{{ .Values.integrations.github.secret.name }}'
{{- end }}
{{- if .Values.integrations.gitlab.enabled }}
            - secretRef:
                name: '{{ .Values.integrations.gitlab.secret.name }}'
{{- end }}
{{- if .Values.integrations.jira.enabled }}
            - secretRef:
                name: '{{ .Values.integrations.jira.secret.name }}'
{{- end }}
{{- if .Values.integrations.pagerduty.enabled }}
            - secretRef:
                name: '{{ .Values.integrations.pagerduty.secret.name }}'
{{- end }}
{{- if .Values.integrations.slack.enabled }}
            - secretRef:
                name: '{{ .Values.integrations.slack.secret.name }}'
{{- end }}
{{- end }}

{{- define "github.install.url" -}}
https://github.com/apps/{{ required "please provide 'integrations.github.secret.appName'" .Values.integrations.github.secret.appName | urlquery }}/installations/new
{{- end }}

{{- define "opslevel.image" -}}
{{ .Values.global.proxy }}{{if .Values.global.proxy }}/{{ end }}{{ .Values.opslevel.image.repository }}:{{ .Values.opslevel.image.tag }}{{- if .Values.opslevel.image.digest }}@{{ .Values.opslevel.image.digest }}{{- end }}
{{- end }}

{{- define "opssight.image" -}}
{{ .Values.global.proxy }}{{if .Values.global.proxy }}/{{ end }}{{ .Values.opssight.image.repository }}:{{ .Values.opssight.image.tag }}{{- if .Values.opssight.image.digest }}@{{ .Values.opssight.image.digest }}{{- end }}
{{- end }}

{{- define "mysql.image" -}}
{{ .Values.global.proxy }}{{if .Values.global.proxy }}/{{ end }}{{ .Values.mysql.image.repository }}:{{ .Values.mysql.image.tag }}{{- if .Values.mysql.image.digest }}@{{ .Values.mysql.image.digest }}{{- end }}
{{- end }}

{{- define "redis.image" -}}
{{ .Values.global.proxy }}{{if .Values.global.proxy }}/{{ end }}{{ .Values.redis.image.repository }}:{{ .Values.redis.image.tag }}{{- if .Values.redis.image.digest }}@{{ .Values.redis.image.digest }}{{- end }}
{{- end }}

{{- define "postgres.image" -}}
{{ .Values.global.proxy }}{{if .Values.global.proxy }}/{{ end }}{{ .Values.postgres.image.repository }}:{{ .Values.postgres.image.tag }}{{- if .Values.postgres.image.digest }}@{{ .Values.postgres.image.digest }}{{- end }}
{{- end }}

{{- define "elasticsearch.image" -}}
{{ .Values.global.proxy }}{{if .Values.global.proxy }}/{{ end }}{{ .Values.elasticsearch.image.repository }}:{{ .Values.elasticsearch.image.tag }}{{- if .Values.elasticsearch.image.digest }}@{{ .Values.elasticsearch.image.digest }}{{- end }}
{{- end }}

{{- define "objectStorage.image" -}}
{{ .Values.global.proxy }}{{if .Values.global.proxy }}/{{ end }}{{ .Values.objectStorage.image.repository }}:{{ .Values.objectStorage.image.tag }}{{- if .Values.objectStorage.image.digest }}@{{ .Values.objectStorage.image.digest }}{{- end }}
{{- end }}

{{- define "objectStorageCLI.image" -}}
{{ .Values.global.proxy }}{{if .Values.global.proxy }}/{{ end }}{{ .Values.objectStorage.image.repositoryCLI }}:{{ .Values.objectStorage.image.tagCLI }}{{- if .Values.objectStorage.image.digestCLI }}@{{ .Values.objectStorage.image.digestCLI }}{{- end }}
{{- end }}

{{- define "runner.image" -}}
{{ .Values.runner.image.repository }}:{{ .Values.runner.image.tag }}{{- if .Values.runner.image.digest }}@{{ .Values.runner.image.digest }}{{- end }}
{{- end }}

{{- define "faktory.image" -}}
{{ .Values.global.proxy }}{{if .Values.global.proxy }}/{{ end }}{{ .Values.faktory.image.repository }}:{{ .Values.faktory.image.tag }}{{- if .Values.faktory.image.digest }}@{{ .Values.faktory.image.digest }}{{- end }}
{{- end }}

{{/*
Credentials the app containers read straight from the Secret that owns them, so an
externally managed opslevel Secret never has to repeat them. env wins over envFrom.
FAKTORY_URL is assembled by the kubelet from FAKTORY_PASSWORD, defined just above it.
*/}}
{{- define "faktory.env" -}}
- name: FAKTORY_PASSWORD
  valueFrom:
    secretKeyRef:
      name: '{{ .Values.faktory.secret.name }}'
      key: FAKTORY_PASSWORD
- name: FAKTORY_URL
  value: 'tcp://admin:$(FAKTORY_PASSWORD)@faktory:7419'
{{- end }}

{{- define "opslevel.credentials.env" -}}
- name: DATABASE_PASSWORD
  valueFrom:
    secretKeyRef:
      name: '{{ .Values.mysql.secret.name }}'
      key: MYSQL_ROOT_PASSWORD
- name: ELASTICSEARCH_PASSWORD
  valueFrom:
    secretKeyRef:
      name: '{{ .Values.elasticsearch.secret.name }}'
      key: ELASTIC_PASSWORD
      optional: true
{{ include "faktory.env" . }}
{{- end }}

{{- define "opssight.credentials.env" -}}
- name: DB_PASSWORD
  valueFrom:
    secretKeyRef:
      name: '{{ .Values.postgres.secret.name }}'
      key: POSTGRES_PASSWORD
- name: REDIS_PASSWORD
  valueFrom:
    secretKeyRef:
      name: '{{ .Values.redis.secret.name }}'
      key: REDIS_PASSWORD
      optional: true
{{- end }}

{{/*
Roll the pods when a password they read from another component's Secret changes in
values. The passwords are hashed with a salt an attacker can't know: the pod's own
high-entropy key when the chart creates the pod's Secret, otherwise the user-supplied
<secret>.checksumSalt, which is then required if any of those passwords is in values.
With create: false and no passwords in values there is nothing to roll on, so no
annotation is rendered. Secrets managed outside the chart don't roll the pods -- use
e.g. Reloader for those.
Args: list <pod's secret values> <values path of that secret> <own salt> <passwords...>
*/}}
{{- define "credentials.checksum" -}}
{{- $secret := index . 0 -}}
{{- $passwords := slice . 3 -}}
{{- if or $secret.create (compact $passwords) -}}
{{- $salt := index . 2 -}}
{{- if not $secret.create -}}
{{- $salt = required (printf "%s.checksumSalt must be set to a random value (e.g. `openssl rand -hex 32`) when %s.create is false and component passwords are set in values" (index . 1) (index . 1)) $secret.checksumSalt -}}
{{- end -}}
checksum/credentials: {{ prepend $passwords $salt | toJson | sha256sum }}
{{- end -}}
{{- end }}

{{- define "opslevel.credentials.checksum" -}}
{{ include "credentials.checksum" (list .Values.opslevel.secret "opslevel.secret" .Values.opslevel.secret.secretKeyBase .Values.mysql.secret.password .Values.elasticsearch.secret.password .Values.faktory.secret.password) }}
{{- end }}

{{- define "opssight.credentials.checksum" -}}
{{ include "credentials.checksum" (list .Values.opssight.secret "opssight.secret" .Values.opssight.secret.secretKeyBase .Values.postgres.secret.password .Values.redis.secret.password) }}
{{- end }}

{{- define "runner.credentials.checksum" -}}
{{ include "credentials.checksum" (list .Values.runner.secret "runner.secret" .Values.runner.secret.token .Values.faktory.secret.password) }}
{{- end }}

{{/*
tech-debt: kept in the chart-created Secrets for one release so pods from the previous
release that restart mid-upgrade still find them. The env refs above take precedence,
and Secrets you manage yourself don't need these keys. Remove in the release after next.
*/}}
{{- define "faktory.legacyUrl" -}}
tcp://admin:{{ .Values.faktory.secret.password }}@faktory:7419
{{- end }}

{{/*
The app image ships its code tree root-owned and unwritable by the runtime user,
so the only paths the app still needs to write are tmp/ (Rails' default file cache
lives at tmp/cache), log/, and /tmp -- Tempfile backs ActiveStorage uploads and
app/models/document.rb. Mounting all three as emptyDir is what makes
readOnlyRootFilesystem: true viable for the app containers.
*/}}
{{- define "opslevel.writableVolumeMounts" -}}
- name: app-tmp
  mountPath: /home/opslevel/tmp
- name: app-log
  mountPath: /home/opslevel/log
- name: system-tmp
  mountPath: /tmp
{{- end }}

{{- define "opslevel.writableVolumes" -}}
- name: app-tmp
  emptyDir: {}
- name: app-log
  emptyDir: {}
- name: system-tmp
  emptyDir: {}
{{- end }}

{{/*
Rails' /up health check (Rails::HealthController). It is exempt from the force_ssl
redirect, so it answers 200 rather than 301 over plain HTTP. HTTPS is only used when
the pod itself terminates TLS (opslevel.tls.enabled).
*/}}
{{- define "opslevel.web.healthCheck" -}}
httpGet:
  {{- if .Values.opslevel.tls.enabled }}
  scheme: "HTTPS"
  {{- end }}
  path: /up
  port: http
  httpHeaders:
    - name: Host
      value: '{{ .Values.opslevel.subdomain }}.{{ .Values.opslevel.domain }}'
{{- end }}

{{/*
opslevel.volumeSize keeps an existing StatefulSet's volume size. Its
volumeClaimTemplates can't change, so a new storageSize default (or an edited
value) would otherwise fail every upgrade; it applies only to fresh installs.
lookup sees nothing under helm template or a client-side dry run, which then
render .size. Args: ns, name (StatefulSet), claim (volumeClaimTemplate), size.
*/}}
{{- define "opslevel.volumeSize" -}}
{{- $size := .size -}}
{{- with lookup "apps/v1" "StatefulSet" .ns .name -}}
{{- range .spec.volumeClaimTemplates -}}
{{- if eq .metadata.name $.claim -}}{{- $size = .spec.resources.requests.storage -}}{{- end -}}
{{- end -}}
{{- end -}}
{{- $size -}}
{{- end -}}
