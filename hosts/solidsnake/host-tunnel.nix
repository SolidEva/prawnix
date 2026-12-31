{ self, sources, config, lib, pkgs, ... }:

let

wireguard_limiter = "WIREGUARD-LIMITER";
wireguard_peer_post_chain = "WIREGUARD-PEER-POST";

ignore_result = " >/dev/null 2>/dev/null || true";

docker_ipv4_subnet = "192.168.111.0/24";
docker_ipv4_address = "192.168.111.1";
wireguard_ipv4_subnet = "10.99.99.0/24";
wireguard_ipv4_address = "10.99.99.9";
wireguard_peer_ipv4_address = "10.99.99.1";

docker_ipv6_subnet = "fd31:dead:cafe::/64";
docker_ipv6_address = "fd31:dead:cafe::1";
wireguard_ipv6_subnet = "fd31:bf08:57cb::/64";
wireguard_ipv6_address = "fd31:bf08:57cb::9";
wireguard_peer_ipv6_address = "fd31:bf08:57cb::1";

secrets = import "${sources.prawnix-secrets-solidsnake}/default.nix";
in

{

  # for use with a docker compose that looks something like this
  #   # docker-compose.yml
  # services:
  #   <blah>-isolated:
  #     image: <blah>
  #     container_name: <blah>-isolated
  #     restart: unless-stopped
  #     security_opt:
  #       - no-new-privileges:true
  #     networks:
  #       - isolated
  #     dns:
  #       - fd31:bf08:57cb::1
  #       - 10.99.99.1
  #     ports:
  #       - "[fd31:bf08:57cb::9]:4480:80"
  #       - "[fd31:bf08:57cb::9]:4443:443"
  #       - "[10.99.99.9]:4480:80"
  #       - "[10.99.99.9]:4443:443"
  #     volumes:
  #
  # networks:
  #   isolated:
  #     enable_ipv6: true
  #     enable_ipv4: true
  #     driver_opts:
  #       # ensures the container doesn't use some other ip/network device if the system routes/firewall is misconfigured
  #       com.docker.network.bridge.name: isolatedbridge
  #       com.docker.network.host_ipv6: fd31:bf08:57cb::9
  #       com.docker.network.host_ipv4: 10.99.99.9
  #       com.docker.network.bridge.enable_ip_masquerade: "false"
  #       com.docker.network.driver.mtu: "1380"
  #     ipam:
  #        config:
  #          - subnet: fd31:dead:cafe::/64
  #            gateway: fd31:dead:cafe::1
  #          - subnet: 192.168.111.0/24
  #            gateway: 192.168.111.1
  #     name: isolated

  networking.firewall.allowedUDPPorts = [ 51821 ];


  # don't allow decoyoctopus to access ssh, web
  # might need something like this? https://discourse.nixos.org/t/firewall-source-destination-ips/8919/4
  networking.firewall.extraCommands = ''

  # IPV6 rules
  ip6tables -w -t nat --new-chain ${wireguard_peer_post_chain} 2>/dev/null || true
  ip6tables -w -t nat -A POSTROUTING -j ${wireguard_peer_post_chain}
  ip6tables -w -t nat -A ${wireguard_peer_post_chain} -o wg0 -j MASQUERADE

  ip6tables -w --new-chain ${wireguard_limiter} 2>/dev/null || true
  ip6tables -w -A INPUT -j ${wireguard_limiter}
  ip6tables -w -A ${wireguard_limiter} -p ipv6-icmp -i wg0 -j ACCEPT
  ip6tables -w -A ${wireguard_limiter} -i wg0 -j DROP

  # IPV4 rules
  iptables -w -t nat --new-chain ${wireguard_peer_post_chain} 2>/dev/null || true
  iptables -w -t nat -A POSTROUTING -j ${wireguard_peer_post_chain}
  iptables -w -t nat -A ${wireguard_peer_post_chain} -o wg0 -j MASQUERADE

  iptables -w --new-chain ${wireguard_limiter} 2>/dev/null || true
  iptables -w -A INPUT -j ${wireguard_limiter}
  iptables -w -A ${wireguard_limiter} -p icmp -i wg0 -j ACCEPT
  iptables -w -A ${wireguard_limiter} -i wg0 -j DROP
  '';

  # clean up our chain, otherwise every rebuild just adds the rules again and again :p
  networking.firewall.extraStopCommands = ''
  ip6tables -w -t nat -D POSTROUTING -j ${wireguard_peer_post_chain} ${ignore_result}
  ip6tables -w -t nat --flush ${wireguard_peer_post_chain} ${ignore_result}
  ip6tables -w -t nat --delete-chain ${wireguard_peer_post_chain} ${ignore_result}

  iptables -w -t nat -D POSTROUTING -j ${wireguard_peer_post_chain} ${ignore_result}
  iptables -w -t nat --flush ${wireguard_peer_post_chain} ${ignore_result}
  iptables -w -t nat --delete-chain ${wireguard_peer_post_chain} ${ignore_result}

  ip6tables -w -D INPUT -j ${wireguard_limiter} ${ignore_result}
  ip6tables -w --flush ${wireguard_limiter} ${ignore_result}
  ip6tables -w --delete-chain ${wireguard_limiter} ${ignore_result}

  iptables -w -D INPUT -j ${wireguard_limiter} ${ignore_result}
  iptables -w --flush ${wireguard_limiter} ${ignore_result}
  iptables -w --delete-chain ${wireguard_limiter} ${ignore_result}
  '';



  systemd.network = {
    enable = true;

    networks."50-isolatedbridge" = {
      matchConfig.Name = "isolatedbridge";
      DHCP = "no";
      address = [
        # the isolated docker bridges address
        "${docker_ipv6_address}/64"
        "${docker_ipv4_address}/24"
      ];
      routes = [
        #
        {
          # get systemd to run
          # sudo ip -6 route add to fd31:dead:cafe::/64 dev isolatedbridge table 242
          # so the containers can talk to eachother using the bridge
          # normally, docker handles this for us by adding routes to the main table
          # but our ip rules force all packets into our table (242)
          # so we have to create our rules ourselves
          Destination = docker_ipv6_subnet;
          Table = "242";
        }
        {
          Destination = docker_ipv4_subnet;
          Table = "242";
        }
      ];
    };

    networks."50-wg0" = {
      matchConfig.Name = "wg0";
      DHCP = "no";

      address = [
        # our address on the wg network
        "${wireguard_ipv6_address}/64"
        "${wireguard_ipv4_address}/24"
      ];

      networkConfig = {
        IPv6AcceptRA = false;
        IPv6Forwarding = true;
        IPMasquerade = "both";
      };

      linkConfig.RequiredForOnline = "no";

      # Manually create the only allowed route to the docker container
      # can use nmap to test that this worked properly
      routingPolicyRules = [
        #IPV6
        # tell traffic from our docker subnet to use our routing table
        {
          From = docker_ipv6_subnet;
          Table = "242";
          Priority=10;
        }
        # tell traffic from our wireguard subnet to use our routing table
        {
          From = wireguard_ipv6_subnet;
          Table = "242";
          Priority=10;
        }

        #IPV4
        # tell traffic from our docker subnet to use our routing table
        {
          From = docker_ipv4_subnet;
          Table = "242";
          Priority=10;
        }
        # tell traffic from our wireguard subnet to use our routing table
        {
          From = wireguard_ipv4_subnet;
          Table = "242";
          Priority=10;
        }

      ];

      routes = [
        {
          Gateway = wireguard_peer_ipv6_address;
          Metric = 4294967295; # heavily discourage use of this route
          Table = "242";
        }

        # ensure nothing from our docker subnet can escape if it fails to route elsewhere
        {
          Source = docker_ipv6_subnet;
          Destination = "::/0";
          Type = "blackhole";
          Metric = 3;
          Table = "242";
        }
        # route traffic from our docker subnet over the wireguard link
        {
          Gateway = wireguard_peer_ipv6_address;
          Source = docker_ipv6_subnet;
          # GatewayOnLink= true; # lets us insert the rules without the kernel complaining
          # IPv6Preference= "high";
          Table = "242";
          Metric = 2;
        }

        {
          Gateway = wireguard_peer_ipv4_address;
          Metric = 4294967295; # heavily discourage use of this route
          Table = "242";
        }

        # ensure nothing from our docker subnet can escape if it fails to route elsewhere
        {
          Source = docker_ipv4_subnet;
          Destination = "0.0.0.0/0";
          Type = "blackhole";
          Metric = 3;
          Table = "242";
        }
        # route traffic from our docker subnet over the wireguard link
        {
          Gateway = wireguard_peer_ipv4_address;
          Source = docker_ipv4_subnet;
          # GatewayOnLink= true; # lets us insert the rules without the kernel complaining
          # IPv6Preference= "high";
          Table = "242";
          Metric = 2;
        }

      ];
    };

    netdevs."50-wg0" = {
      netdevConfig = {
        Kind = "wireguard";
        Name = "wg0";
        MTUBytes = 1380;
      };

      wireguardConfig = {
        ListenPort = 51821;

        PrivateKeyFile = config.sops.secrets."wireguard/decoyoctopus/privatekey".path;

        # we define our own routes to isolate traffic
        RouteTable = "off";
      };
      wireguardPeers = [
        {
          # laptop wg conf
          PublicKeyFile = config.sops.secrets."wireguard/decoyoctopus/peer_publickey".path;
          AllowedIPs = [
            "::/0"
            "0.0.0.0/0"
          ];
          Endpoint = secrets.wireguard.decoyoctopus.endpoint;
          PersistentKeepalive = 25;
        }
      ];
    };
  };

}
