# Agent Instructions

This file is the entry point for AI agents working in this repository.

## Project Overview

- This repo manages a **bare-metal OKD cluster"**, a **Kubernetes cluster** running on **CoreOS** (3 control-plane nodes), a **pi-k8s** (Raspberry Pis cluster).
- Applications are deployed via **ArgoCD GitOps**.
- Kubernetes manifests live in `kubernetes/` — this is the source of truth for active clusters.
- Agents must **never commit files** on the user's behalf. Always present diffs and let the user commit themselves.
- **Plan mode = read-only.** Never write to files in plan mode. Only write files in build mode.

## Repository Map

| Path                              | Purpose                                                                                                                                                                          |
| --------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `kubernetes/`                     | **Active** cluster manifests (Kustomize) — source of truth for clusters (argocd, cert-manager, cilium, rook-ceph, kube-vip, etc.)                                                |
| `ansible/k8s-on-coreos/`          | CoreOS Kubernetes bootstrap/maintenance — FCOS ISO creation, ignition, and Ansible playbooks (`install-k8s.yaml`, `install-cilium.yaml`, `reset-k8s.yaml`, `upgrade-v1.37.yaml`) |
| `ansible/k8s-on-raspberry-pi-os/` | Raspberry Pi OS Kubernetes bootstrap Ansible (`install-k8s.yaml`)                                                                                                                |
| `container-images/`               | Custom Containerfiles (`apache`, `coreos-kubernetes`, `argocd-sidecar-avp`)                                                                                                      |
| `scripts/`                        | Helper scripts (iSCSI, manifest generation, namespace cleanup, WIF config)                                                                                                       |
| `tests/`                          | Kustomize test overlays (WIF test, base)                                                                                                                                         |
| `docs/`                           | Operational docs (Proxmox, libvirt, firewalld, SELinux, storage, etc.)                                                                                                           |
| `staging/`                        | Staging / draft configs — **not** authoritative                                                                                                                                  |

## Conventions

### Kubernetes manifests (Kustomize)

- Layout per component: `kubernetes/<component>/{base,overlays/<target>}` with a `kustomization.yaml` at each level.
- Active overlay target: `k8s` (the active cluster). Pi overlay: `pi-k8s` (active cluster).
- After editing any `kustomization.yaml`, run `k8s-gitops-ci kustomize-fix -dir kubernetes/<component>` to normalize field ordering.
- **Secrets**: prefer **External Secrets Operator** (`ExternalSecret` resources). Never commit plaintext secrets. AVP placeholders (`<path:...#key>`) are used only when ESO cannot express the requirement.
- The `k8s-gitops-ci` tool is used for local validation — see [CI Validation](#ci-validation) below.

### Manifest authoring

- YAML indent: 2 spaces.
- `---` document marker required at top of files.
- Follow the Kustomize conventions: `base/` has the canonical resource, `overlays/<target>/` has patches and additions.

### OpenTofu

- Active OpenTofu: `opentofu/gcp-projects/` — manages GCP org and project metadata.
- Active OpenTofu: `opentofu/okd/` — manages cloud resources for the OKD cluster.
- State is stored in GCS backends. Authenticate with Application Default Credentials (`gcloud auth application-default login`); do not put credentials or tokens in the backend block.

### Ansible

- CoreOS (k8s) playbooks: `ansible/k8s-on-coreos/` (`install-k8s.yaml`, `install-cilium.yaml`, `reset-k8s.yaml`, `upgrade-v1.37.yaml`).
- Raspberry Pi OS (pi-k8s) playbook: `ansible/k8s-on-raspberry-pi-os/` (`install-k8s.yaml`).
- Inventory files live alongside playbooks as `inventory` or `inventory-*.template`.

### Shell, YAML, Markdown

- Shell scripts use `set -o errexit -o nounset -o pipefail`.
- YAML indent is 2 spaces; `---` document marker at top.
- Commit messages should follow Conventional Commits (`feat:`, `fix:`, `chore:`, `build(deps):`, `docs:`, ...).
- All markdown files must use **spaces** (not tabs).

### Pre-commit hooks

- `yamllint`, `shellcheck`, `markdownlint`, `trailing-whitespace`, `end-of-file-fixer`, `check-yaml`, `check-merge-conflict`, `detect-private-key`.
- Linting config: `.github/linters/.yamllint.yaml`, `.markdownlint.json`.

## CI Validation

- **Local iteration**: `k8s-gitops-ci test --app kubernetes/<component> --cluster k8s --disable-checks avp`
- **Full repo scan**: `k8s-gitops-ci test --all --disable-checks avp`.
- Always pass `--disable-checks avp` unless `VAULT_ADDR` and `VAULT_TOKEN` are exported.
- Individual linters: `k8s-gitops-ci yamllint`, `k8s-gitops-ci shellcheck`, `k8s-gitops-ci markdownlint`, etc.

## Before Committing

- Validate changed files with `k8s-gitops-ci`.
- Ensure pre-commit hooks pass.
- **Never auto-commit.** Present your changes and let the user commit.

## Plan Mode vs Build Mode

- **Plan mode is read-only.** Never write to files while in plan mode. Only analyze, read, and propose.
- **Build mode is write-only.** Only write files (edit, create, delete) in build mode after the user has approved the plan.
- When in plan mode, present your findings, proposed changes, and reasoning. Let the user decide when to switch to build mode.

## Out of Scope

- `staging/` — draft configs, not authoritative
