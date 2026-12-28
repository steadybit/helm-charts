{{- /*
extensionlib.networkPolicy will render a Kubernetes NetworkPolicy that only admits the Steadybit agent to the
extension port. Renders nothing unless networkPolicy.create or global.networkPolicy.create is set.

The health port stays open to everyone: kubelet probes arrive from the node, which a pod or namespace selector
cannot match, and not every CNI exempts them from network policies.

This takes an array of these values:
- the top context
- the port of the extension
- the health port of the extension

Supported values of the consumer chart (all optional):
- networkPolicy.create: render the policy, defaults to global.networkPolicy.create. An explicit false wins over the
  global value, so consumer charts must default it to null.
- networkPolicy.agent.podSelector: label selector of the agent pods, defaults to the label set by the agent chart
- networkPolicy.agent.namespaceSelector: label selector of the agent namespace, defaults to the release namespace
- networkPolicy.extraIngress: additional ingress rules
*/}}
{{- define "extensionlib.networkPolicy" -}}
{{- $top := index . 0 -}}
{{- $port := index . 1 -}}
{{- $healthPort := index . 2 -}}
{{- $networkPolicy := $top.Values.networkPolicy | default dict -}}
{{- $agent := $networkPolicy.agent | default dict -}}
{{- $globalNetworkPolicy := (dig "networkPolicy" dict ($top.Values.global | default dict)) | default dict -}}
{{- $create := false -}}
{{- /* range visits the keys in alphabetical order, so the chart-level value is applied last and wins */ -}}
{{- range $key, $value := dict "global.networkPolicy.create" $globalNetworkPolicy.create "networkPolicy.create" $networkPolicy.create -}}
{{- if kindIs "bool" $value -}}
{{- $create = $value -}}
{{- else if not (kindIs "invalid" $value) -}}
{{- fail (printf "%s must be a boolean, got %s" $key (toJson $value)) -}}
{{- end -}}
{{- end -}}
{{- range $key, $value := dict "networkPolicy.agent.podSelector" $agent.podSelector "networkPolicy.agent.namespaceSelector" $agent.namespaceSelector -}}
{{- if not (or (kindIs "map" $value) (kindIs "invalid" $value)) -}}
{{- fail (printf "%s must be a label selector, got %s" $key (toJson $value)) -}}
{{- end -}}
{{- end -}}
{{- if $create -}}
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: {{ include "extensionlib.names.fullname" $top }}
  namespace: {{ $top.Release.Namespace }}
  {{- with $top.Values.extraLabels }}
  labels:
    {{- toYaml . | nindent 4 }}
  {{- end }}
spec:
  podSelector:
    matchLabels:
      {{- include "extensionlib.selectorLabels" $top | nindent 6 }}
  policyTypes:
    - Ingress
  ingress:
    - from:
        - podSelector:
            {{- toYaml (ternary $agent.podSelector (dict "matchLabels" (dict "steadybit.com/agent" "true")) (kindIs "map" $agent.podSelector)) | nindent 12 }}
          {{- if kindIs "map" $agent.namespaceSelector }}
          namespaceSelector:
            {{- toYaml $agent.namespaceSelector | nindent 12 }}
          {{- end }}
      ports:
        - protocol: TCP
          port: {{ $port }}
    - ports:
        - protocol: TCP
          port: {{ $healthPort }}
    {{- with $networkPolicy.extraIngress }}
    {{- toYaml . | nindent 4 }}
    {{- end }}
{{- end -}}
{{- end -}}
