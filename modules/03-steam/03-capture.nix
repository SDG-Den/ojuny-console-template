/*
  @menu
  displayname = "Capture";
  icon = "media-record-symbolic";
  order = 30;
  description = "Replay buffer, screenshots and the save location";
  category = "03-Steam";
*/

{ self, ... }:
{
  flake.modules.nixos.console-capture = { ... }: {
    imports = [ self.modules.nixos.console-capture-backend ];

    config = {
      # @option widget = "switch"; label = "Replay buffer"; group = "Replay"; groupOrder = 10; order = 10; description = "Run gpu-screen-recorder in the console session. Save the buffer with the ojuny-console-save-replay command; bind it to a controller button in Steam Input.";
      ojuny.console.capture.enable = true;

      # @option widget = "spin"; label = "Buffer length"; group = "Replay"; groupOrder = 10; order = 20; min = 15; max = 600; step = 5; unit = "s"; visibleWhen.path = "ojuny.console.capture.enable"; visibleWhen.equals = true; description = "Seconds kept in the replay buffer.";
      ojuny.console.capture.replaySeconds = 60;

      # @option widget = "text"; label = "Save directory"; group = "Storage"; groupOrder = 20; order = 10; description = "Absolute path, or a path relative to the primary user's home. Empty uses ~/Videos/ojuny-console. Point this at a network mount on the Mounts page to store captures off the console.";
      ojuny.console.capture.outputDirectory = "";
    };
  };
}
