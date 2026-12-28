# Extension Network Policy

An extension executes every request it receives on its extension port. Unless [mutual TLS](./tls.md#enabling-mutual-tls) is configured, any workload that can reach this port can start the extension's actions. The extension Helm charts can create a Kubernetes [NetworkPolicy](https://kubernetes.io/docs/concepts/services-networking/network-policies/) that only admits the Steadybit agent to the extension port.

## Enabling the Network Policy

Set the Helm chart value `networkPolicy.create` to `true`.

When the extensions are installed through the agent Helm chart, set `global.networkPolicy.create` to `true` to create the policy for all bundled extensions whose chart offers it. A single extension can deviate from the global value, e.g. with `extension-kubernetes.networkPolicy.create=false`.

The policy

 - admits pods labeled `steadybit.com/agent: "true"` in the namespace of the release to the extension port. The agent Helm chart sets this label.
 - admits everyone to the health port, so that the kubelet probes keep working.
 - does not restrict outgoing traffic of the extension.

## Limitations

 - The policy only has an effect if the cluster's network plugin enforces network policies.
 - Network policies typically do not apply to pods using the host network, e.g. the host and JVM extensions. Their charts do not offer the policy.
 - Network policies are additive. A broader policy selecting the extension pods, e.g. one admitting the whole namespace, still admits those peers.

Use [mutual TLS](./tls.md#enabling-mutual-tls) if you need the extension itself to authenticate the agent.

## Agent in Another Namespace or With Other Labels

| Helm value | Meaning | Default |
|---|---|---|
| `networkPolicy.agent.podSelector` | Label selector of the agent pods | `matchLabels: {steadybit.com/agent: "true"}` |
| `networkPolicy.agent.namespaceSelector` | Label selector of the namespace the agent runs in | the namespace of the release |

```yaml
networkPolicy:
  create: true
  agent:
    namespaceSelector:
      matchLabels:
        kubernetes.io/metadata.name: steadybit-agent
```

## Admitting Other Clients

Add further ingress rules with `networkPolicy.extraIngress`:

```yaml
networkPolicy:
  create: true
  extraIngress:
    - from:
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: monitoring
      ports:
        - protocol: TCP
          port: 8088
```
