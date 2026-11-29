# Pendientes de seguridad y mantenimiento

Nota para retomar el trabajo — 29 de noviembre de 2026.

- **2 · `upgrade`:** implementado. Prepara la nueva generación, muestra los cambios de paquetes y pide confirmación. Si se responde que no, queda el lockfile para revisar y aplicar más tarde con `update`.
- **4 · OpenCode:** seguir con Numtide `2.4.2` por ahora. Cuando se hizo el cambio, el `flake.lock` todavía daba Nixpkgs `2.3.0`. La revisión actual ya da `2.4.1` y su catálogo incluido tiene GPT‑6.2 Sol y Astra; `2.4.2` añade instrucciones específicas para el modelo. Para retirar `llm-agents`, probar primero una sesión con el proveedor habitual y las integraciones de Fish, Herdr y DMS. Claude Code sigue en Nixpkgs.
- **5 · Aislamiento:** aplazado. Mantener `devenv` y `direnv` para el trabajo diario. Para probar dependencias o repos desconocidos, considerar Podman sin privilegios, con una copia del proyecto, sin `HOME`, credenciales ni sockets compartidos. Si el código inspira poca confianza, usar libvirt con una VM sin carpetas compartidas. No se instaló ningún motor ni se cambió la configuración.

**Ya hecho:** DevTools MCP `1.14.0` fijado en Nix y bajo demanda; plugins de Claude con actualización manual. Context7 y Playwright vienen de Nixpkgs. Notario usa `bun ci` y `bun run --bun build` en `Front/Dockerfile`.
