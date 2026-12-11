# frozen_string_literal: true

class LocalInstanceResolverService
  FEDERATED_INSTANCES = [
    {
      node_code: "#BRK-02",
      name: "Berkeley Cooperative Node",
      host: "berkeley-02.common-need.org",
      zips: %w[94701 94702 94703 94704 94705 94706 94707 94708 94709 94710 94720],
      keywords: /berkeley|shattuck|telegraph|albany|university ave/i
    },
    {
      node_code: "#RCH-03",
      name: "Richmond / West County Node",
      host: "richmond-03.common-need.org",
      zips: %w[94801 94803 94804 94805 94806 94530],
      keywords: /richmond|san pablo|el cerrito|pinole|west county|macdonald/i
    },
    {
      node_code: "#SLN-04",
      name: "South County Solidarity Node",
      host: "southcounty-04.common-need.org",
      zips: %w[94577 94578 94579 94580 94541 94544 94545],
      keywords: /san leandro|hayward|san lorenzo|castro valley|ashland|cherryland/i
    },
    {
      node_code: "#WOK-05",
      name: "West Oakland Commons Node",
      host: "westoakland-05.common-need.org",
      zips: %w[94607 94608 94609 94611 94612 94618],
      keywords: /west oakland|emeryville|temescal|mandela|adeline|7th st/i
    },
    {
      node_code: "#OAK-01",
      name: "East Oakland Local Node",
      host: "oakland-01.common-need.org",
      zips: %w[94601 94602 94603 94605 94606 94619 94621],
      keywords: /east oakland|fruitvale|san antonio|macarthur|62nd|international|oakland/i
    }
  ].freeze

  def self.resolve(raw_address)
    addr = raw_address.to_s.strip
    unless addr.empty?
      zip_match = addr[/\b(\d{5})\b/, 1]
      if zip_match
        by_zip = FEDERATED_INSTANCES.find { |inst| inst[:zips].include?(zip_match) }
        return { node_code: by_zip[:node_code], name: by_zip[:name], host: by_zip[:host] } if by_zip
      end

      by_keyword = FEDERATED_INSTANCES.find { |inst| addr.match?(inst[:keywords]) }
      return { node_code: by_keyword[:node_code], name: by_keyword[:name], host: by_keyword[:host] } if by_keyword

      if zip_match
        return {
          node_code: "#LOC-#{zip_match[0, 3]}",
          name: "Neighborhood Local Node (#{zip_match})",
          host: "node-#{zip_match}.common-need.org"
        }
      end
    end

    default = FEDERATED_INSTANCES.last
    { node_code: default[:node_code], name: default[:name], host: default[:host] }
  end
end
