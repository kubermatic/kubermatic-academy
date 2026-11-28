# KubeOne Practitioner course, Chapter 3 (Provision Infrastructure with Terraform).
#
# Terraform merges this file into KubeOne's Hetzner example (main.tf) when it
# sits next to it in tf-infra/. It adds one setting to the control-plane
# servers and changes nothing else: the plan still creates the same 16
# resources and the outputs are the same.
#
# Why: the example attaches the private network with hcloud_server_network
# after the server has booted. The private interface (enp7s0 on cpx servers)
# is then hot-plugged, and on Ubuntu 24.04 cloud-init's hotplug handler
# sometimes misses it. The interface stays down with no 10.x address, the
# load balancer cannot reach the API server on it, and `kubeone apply` fails
# with EOF after about 15 minutes.
#
# This cloud-init config writes a netplan file that brings up every en*
# interface with DHCP, and applies it during first boot. systemd-networkd then
# configures the private interface whenever it appears, before or after
# cloud-init has finished. The public interface is eth0 and is not matched.

resource "hcloud_server" "control_plane" {
  user_data = <<-EOT
    #cloud-config
    write_files:
      - path: /etc/netplan/60-private-network.yaml
        permissions: "0600"
        content: |
          network:
            version: 2
            ethernets:
              private:
                match:
                  name: "en*"
                dhcp4: true
                optional: true
    runcmd:
      - netplan apply
  EOT
}
