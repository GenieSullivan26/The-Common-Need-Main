import consumer from "channels/consumer"

const nodeEl = document.querySelector("[data-local-node-code]")
const nodeCode = nodeEl ? nodeEl.dataset.localNodeCode : "#OAK-01"

consumer.subscriptions.create(
  {
    channel: "SolidarityMeshChannel",
    node_code: nodeCode,
    hub_slug: "all",
    loop_key: "all",
    federation: "true"
  },
  {
    received(data) {
      if (!data) return
      if (window.CommonNeedMesh && typeof window.CommonNeedMesh.applyServerBroadcast === "function") {
        window.CommonNeedMesh.applyServerBroadcast(data)
      }
    }
  }
)
