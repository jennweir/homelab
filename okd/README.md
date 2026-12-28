# OKD

- [OKD](#okd)
  - [Platform Type `baremetal` Inception](#platform-type-baremetal-inception)
    - [Copy generated agent-based installer image to USBs](#copy-generated-agent-based-installer-image-to-usbs)
    - [Watch install after booting from usb](#watch-install-after-booting-from-usb)
    - [Master Node Replacement](#master-node-replacement)
  - [Network Config Architectural Decisions \& Tradeoffs](#network-config-architectural-decisions--tradeoffs)
    - [Performance Validation `iperf` Tests for the Selected 4 Port bond0 2x2 Outlined in Option 1](#performance-validation-iperf-tests-for-the-selected-4-port-bond0-2x2-outlined-in-option-1)
      - [Test #1: 1 Destination IP with 2 Ports](#test-1-1-destination-ip-with-2-ports)
      - [Test #2: 2 Destination IPs with 2 Ports](#test-2-2-destination-ips-with-2-ports)
    - [TLDR; on Network Config](#tldr-on-network-config)
  - [References](#references)

The following `okd/` directory contains the configuration for an OKD cluster of platform type `baremetal` deployed via the agent-based installer using a rendezvous host. The `okd` cluster supports dual-stack ipv4 and ipv6 networking with custom-defined subnets for every configurable network option.

The cluster with the name `okd` is a 3 node baremetal OKD cluster running on 3 custom-built servers.

Kubernetes native deployments are kept in the `kubernetes/` directory as an OKD overlay while OKD-specific resources are kept in this directory. Both follow the overlays pattern (`overlays/okd`).

Hardware specifications and architectural diagrams can be found in this homelab repo's root `README.md`

## Platform Type `baremetal` Inception

```sh
./okd/create-baremetal-iso.sh
```

The script downloads the OKD release tools into a temporary work directory, verifies their checksums, copies `okd/install-config.yaml` and `okd/agent-config.yaml` into it, injects the pull secret and SSH public key, and prints the work directory path on completion.

### Copy generated agent-based installer image to USBs

Use the `AGENT ISO` path printed by `create-baremetal-iso.sh`.

```sh
# Linux
lsblk
umount /dev/sdX
sudo dd if="$AGENT_ISO" of=/dev/sdX bs=1M status=progress
sync

# Mac
diskutil list
diskutil unmountDisk /dev/diskN
sudo dd if="$AGENT_ISO" of=/dev/rdiskN bs=1m status=progress
diskutil eject /dev/diskN
```

### Watch install after booting from usb

Use the work directory path printed by `create-baremetal-iso.sh` (referred to as `$WORK_DIR` below).

```sh
"$WORK_DIR/openshift-install" --dir="${WORK_DIR}/config" agent wait-for bootstrap-complete
"$WORK_DIR/openshift-install" --dir="${WORK_DIR}/config" agent wait-for install-complete
```

> Since rendezvous host refused to pivot with an inability to GET the api vip at port 22623 to obtain its ignition file from the machine config server, completed a master "replacement" by joining the last control plane node manually
> Likely related to [OCPBUGS-138332](https://redhat.atlassian.net/browse/OCPBUGS-138332) and [assisted-installer#2487](https://github.com/openshift/assisted-installer/pull/2487)

### Master Node Replacement

Follow [reference documentation on master replacement](https://docs.okd.io/4.20/nodes/nodes/nodes-nodes-replace-control-plane.html), steps below, and utilize resources in `master-replacement`.

```sh
ISO_URL=$(./openshift-install coreos print-stream-json | jq -r '.architectures.x86_64.artifacts.metal.formats.iso.disk.location')
echo "$ISO_URL"
curl -L -o scos-live.x86_64.iso "$ISO_URL"

# Modify the scos-live downloaded image in place
podman run --pull=always --rm \
  -v "$(pwd):/data" -w /data \
  quay.io/coreos/coreos-installer:release \
  iso customize scos-live.x86_64.iso \
  --dest-ignition new_controlplane.ign \
  --network-nmstate new_controlplane_nmstate.yaml \
  --dest-device /dev/disk/by-id/wwn-0x500a0751e6e03d09 \
  -f

sudo dd if=scos-live.x86_64.iso of=/dev/rdiskN bs=1m status=progress
```

## Network Config Architectural Decisions & Tradeoffs

To maximize hardware capabilities and constraints in supporting high availability and high throughput, 3 nmstate bonding options were strongly considered for the OKD hosts nmstate `agent-config` configuration at cluster inception.

1. **2x2 802.3ad:** 1x 4 port bond0 where 2/4 NIC ports are plugged into one switch and the other 2/4 ports are plugged into a second switch. Intention is to provide 20Gbps active connection between nodes in the cluster with 20Gbps failover.
1. **3x1 802.3ad:** 1x 4 port bond0 where 3/4 NIC ports are plugged into one switch and the other 1/4 ports are plugged into a second switch. Intention is to provide 30gbps active connection between nodes in the cluster with 10Gbps failover.
1. **2x2 active-passive:** 2x 2 port bond0 where 1/2 NIC ports are plugged into one switch and the other 1/2 ports are plugged into a second switch. 2x 2 port bond 1 where 1/2 NIC ports are plugged into one switch and the other 1/2 ports are plugged into the second switch. Intention is to tag traffic to a particular bond where within each bond they are each utilizing active-backup link aggregation. Intention is to maximize at 10Gbps per bond with 10Gbps failover to the passive port in each respective bond.

nmstate config for one node under the network config of options 1 and 2:

```yaml
- name: bond0
 type: bond
 state: up
 mtu: 9000
 mac-address: 98:b7:85:25:a7:db
 ipv4:
   enabled: true
   address:
     - ip: 10.151.10.11
       prefix-length: 24
   dhcp: false
 ipv6:
   enabled: true
   address:
     - ip: fd1e:b788:e63c:10::11
       prefix-length: 64
   dhcp: false
   autoconf: false
 link-aggregation:
   mode: 802.3ad
   options:
     ad_select: bandwidth
     lacp_rate: fast
     miimon: 100
     xmit_hash_policy: layer3+4
   port:
     - enp1s0f0np0
     - enp1s0f1np1
     - enp1s0f2np2
     - enp1s0f3np3
dns-resolver:
config:
 server:
   - 10.151.10.1
   - fd1e:b788:e63c:10::1
routes:
config:
 - destination: 0.0.0.0/0
   next-hop-address: 10.151.10.1
   next-hop-interface: bond0
   table-id: 254
 - destination: ::/0
   next-hop-address: fd1e:b788:e63c:10::1
   next-hop-interface: bond0
   table-id: 254
```

> The difference between options 1 and 2 occurs at the configuration of aggregated ports on the switches

nmstate config for one node under the network config of option 3:

```yaml
- name: bond0
  type: bond
  state: up
  mtu: 9000
  mac-address: 98:b7:85:25:a7:db
  ipv4:
    enabled: true
    address:
      - ip: 10.151.10.11
        prefix-length: 24
    dhcp: false
  ipv6:
    enabled: true
    address:
      - ip: fd1e:b788:e63c:10::11
        prefix-length: 64
    dhcp: false
    autoconf: false
  link-aggregation:
    mode: active-backup
    options:
      miimon: 100
      primary: enp1s0f0np0
    port:
      - enp1s0f0np0
      - enp1s0f2np2
- name: bond1
  type: bond
  state: up
  mtu: 9000
  mac-address: 98:b7:85:25:a7:dc
  ipv4:
    enabled: true
    dhcp: true
    auto-routes: false
    auto-dns: false
  ipv6:
    enabled: true
    dhcp: true
    autoconf: true
    auto-routes: false
    auto-dns: false
  link-aggregation:
    mode: active-backup
    options:
      miimon: 100
      primary: enp1s0f1np1
    port:
      - enp1s0f1np1
      - enp1s0f3np3
dns-resolver:
config:
  server:
    - 10.151.10.1
    - fd1e:b788:e63c:10::1
routes:
config:
  - destination: 0.0.0.0/0
    next-hop-address: 10.151.10.1
    next-hop-interface: bond0
    table-id: 254
  - destination: ::/0
    next-hop-address: fd1e:b788:e63c:10::1
    next-hop-interface: bond0
    table-id: 254
```

### Performance Validation `iperf` Tests for the Selected 4 Port bond0 2x2 Outlined in Option 1

Validates a maximum of 20Gbps is achieved when traffic is reaching two different destination IPs and a maximum of 10Gbps when traffic is reaching a single destination IP. This occurs due to the Unifi USW Aggregation switches not supporting layer 4 LACP; the OKD hosts spread outgoing streams across both NIC ports via layer3+4, while the switch funnels all incoming packets and response traffic back down a single link.

#### Test #1: 1 Destination IP with 2 Ports

On node #1:

```sh
for port in 5201 5202; do
  sudo podman run -d --rm --name iperf3-$port --network=host quay.io/networkstatic/iperf3 -s -p $port
done
```

On node #2:

> To see which port traffic is originating from, in a separate terminal on node #2
>
> ````sh
> for i in {1..15}; do
>   awk 'NR>2 {gsub(/:/,"",$1); rx[$1]=$2; tx[$1]=$10} END {for (i in rx) print i, rx[i], tx[i]}' /proc/net/dev > /tmp/n1
>   sleep 1
>   awk 'NR==FNR {rx[$1]=$2; tx[$1]=$3; next} $1 ~ /^(enp1s0f0|enp1s0f1)/ {gsub(/:/,"",$1); printf "%-14s RX: %8.2f Mbps | TX: %8.2f Mbps\n", $1, ($2-rx[$1])*8/1e6, ($10-tx[$1])*8/1e6}' /tmp/n1 /proc/net/dev
>   echo "---"
> done
> wait
> ```sh
>
> enp1s0f0np0    RX:     0.05 Mbps | TX:  1676.48 Mbps
> enp1s0f1np1    RX:    14.31 Mbps | TX:  7011.75 Mbps
> ---
> enp1s0f0np0    RX:     0.06 Mbps | TX:  1733.76 Mbps
> enp1s0f1np1    RX:    15.10 Mbps | TX:  8383.98 Mbps
> ---
> enp1s0f0np0    RX:     0.00 Mbps | TX:  1906.20 Mbps
> enp1s0f1np1    RX:    18.24 Mbps | TX:  8209.66 Mbps
> ---
> enp1s0f0np0    RX:     0.00 Mbps | TX:  1556.94 Mbps
> enp1s0f1np1    RX:    15.24 Mbps | TX:  8556.75 Mbps
> ---
> enp1s0f0np0    RX:     0.01 Mbps | TX:  1989.26 Mbps
> enp1s0f1np1    RX:    16.00 Mbps | TX:  8128.55 Mbps
>
> This demonstrates a total of 10Gbps of traffic is being sent from the OKD hosts split across multiple NIC ports. However, on the receiver, this same test yields all traffic entering back to the host on a single port.
> ````

```sh
for port in 5201 5202; do
  sudo podman run --rm --network=host quay.io/networkstatic/iperf3 \
    -c 10.151.10.11 -p $port -P 4 -t 20 > /tmp/iperf_$port.log &
done
wait
grep -E "SUM.*(sender|receiver)" /tmp/iperf_520[12].log
```

which yielded:

```sh
/tmp/iperf_5201.log:[SUM]   0.00-20.00  sec  11.5 GBytes  4.93 Gbits/sec  14882             sender
/tmp/iperf_5201.log:[SUM]   0.00-20.00  sec  11.5 GBytes  4.92 Gbits/sec                  receiver
/tmp/iperf_5202.log:[SUM]   0.00-20.00  sec  11.6 GBytes  4.99 Gbits/sec  14680             sender
/tmp/iperf_5202.log:[SUM]   0.00-20.00  sec  11.6 GBytes  4.99 Gbits/sec                  receiver
```

On node #1:

```sh
sudo podman stop iperf3-5201 iperf3-5202
```

#### Test #2: 2 Destination IPs with 2 Ports

On node #1:

```sh
sudo ip addr add 10.151.10.111/24 dev br-ex

for port in 5201 5202; do
  sudo podman run -d --rm --name iperf3-$port --network=host quay.io/networkstatic/iperf3 -s -p $port
done
```

On node #2:

```sh
sudo podman run --rm --network=host quay.io/networkstatic/iperf3 -c 10.151.10.11 -p 5201 -P 4 -t 20 > /tmp/iperf_11.log &
sudo podman run --rm --network=host quay.io/networkstatic/iperf3 -c 10.151.10.111 -p 5202 -P 4 -t 20 > /tmp/iperf_111.log &
wait
grep -E "SUM.*(sender|receiver)" /tmp/iperf_11*.log
```

which yielded:

```sh
/tmp/iperf_111.log
/tmp/iperf_11.log:[SUM]   0.00-20.00  sec  23.1 GBytes  9.90 Gbits/sec  410             sender
/tmp/iperf_11.log:[SUM]   0.00-20.00  sec  23.0 GBytes  9.90 Gbits/sec                  receiver
/tmp/iperf_111.log:[SUM]   0.00-20.00  sec  23.1 GBytes  9.90 Gbits/sec   42             sender
/tmp/iperf_111.log:[SUM]   0.00-20.00  sec  23.0 GBytes  9.90 Gbits/sec                  receiver
```

On node #1:

```sh
sudo podman stop iperf3-5201 iperf3-5202
sudo ip addr del 10.151.10.111/24 dev br-ex
```

### TLDR; on Network Config

1. **2x2 802.3ad:** Guaranteed 10Gbps with 10Gbps failover across switches. Best case 20Gbps with 20Gbps failover across switches when considering separate IPs. All traffic within one bond.
2. **3x1 802.3ad:** Guaranteed 10Gbps with 10Gbps failover across switches. Best case 30Gbps with 10Gbps failover across switches. All traffic within one bond.
3. **2x2 active-passive:** Guaranteed 10Gbps with 10Gbps failover. Traffic split up between bonds ahead of time with no crossover.

Given the hardware capabilities and constraints of not supporting layer 4 LACP in consumer, non-enterprise switches, the configured option 1 **2x2 802.3ad:** offered the best high availability and failover performance while simultanesouly keeping the configuration symmetric, maintaining traffic flexibility.

## References

<https://github.com/okd-project/okd/releases>
<https://amd64.origin.releases.ci.openshift.org/#5-scos-stable>
<https://docs.okd.io/4.20/nodes/nodes/nodes-nodes-replace-control-plane.html>
