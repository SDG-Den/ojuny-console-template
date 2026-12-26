/*
  @menu
  displayname = "Casting receiver";
  icon = "network-wireless-symbolic";
  order = 45;
  description = "Always-on cast receivers for AirPlay, Android YouTube, Spotify Connect and Miracast";
  category = "04-Applications";
*/

{ self, ... }:
{
  flake.modules.nixos.applications-casting = { ... }: {
    imports = [ self.modules.nixos.console-casting-backend ];

    config = {
      # @option widget = "switch"; label = "Casting receiver"; group = "Receiver"; groupOrder = 10; order = 10; description = "Advertise the console as a cast receiver while the console session is running. The console account must be logged in, which auto-login provides by default.";
      ojuny.console.casting.enable = true;

      # @option widget = "text"; label = "Friendly name"; group = "Receiver"; groupOrder = 10; order = 20; visibleWhen.path = "ojuny.console.casting.enable"; visibleWhen.equals = true; description = "Name shown in cast menus and media pickers. Empty uses the hostname.";
      ojuny.console.casting.name = "";

      # @option widget = "switch"; label = "AirPlay"; group = "Receivers"; groupOrder = 20; order = 10; visibleWhen.path = "ojuny.console.casting.enable"; visibleWhen.equals = true; description = "Receive AirPlay video and audio with UxPlay, including YouTube from the iOS app via HLS and screen mirroring.";
      ojuny.console.casting.airplay = true;

      # @option widget = "switch"; label = "Android YouTube"; group = "Receivers"; groupOrder = 20; order = 20; visibleWhen.path = "ojuny.console.casting.enable"; visibleWhen.equals = true; description = "Advertise a DIAL YouTube app and receive YouTube Lounge casts from the Android YouTube app.";
      ojuny.console.casting.youtubeDial = true;

      # @option widget = "switch"; label = "Spotify Connect"; group = "Receivers"; groupOrder = 20; order = 30; visibleWhen.path = "ojuny.console.casting.enable"; visibleWhen.equals = true; description = "Receive Spotify Connect playback with librespot and play it through PipeWire.";
      ojuny.console.casting.spotify = true;

      # @option widget = "switch"; label = "AirPlay audio"; group = "Receivers"; groupOrder = 20; order = 40; visibleWhen.path = "ojuny.console.casting.enable"; visibleWhen.equals = true; description = "Receive AirPlay audio with shairport-sync and play it through PipeWire.";
      ojuny.console.casting.airplayAudio = true;

      # @option widget = "switch"; label = "Miracast"; group = "Receivers"; groupOrder = 20; order = 50; visibleWhen.path = "ojuny.console.casting.enable"; visibleWhen.equals = true; description = "Receive Miracast screen mirroring with miraclecast. Requires a Wi-Fi Direct capable adapter.";
      ojuny.console.casting.miracast = false;

      # @option widget = "text"; label = "Miracast interface"; group = "Receivers"; groupOrder = 20; order = 60; visibleWhen.path = "ojuny.console.casting.miracast"; visibleWhen.equals = true; description = "Wireless interface used by miracle-wifid for Wi-Fi Direct, for example wlan0.";
      ojuny.console.casting.miracastInterface = "";
    };
  };
}
