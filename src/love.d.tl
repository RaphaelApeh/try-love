
global enum GameState
   "over"
   "menu"
   "choose"
   "roll"
end

global record love
   load: function()
   draw: function()
   update: function(dt: number)
   keypressed: function(key: KeyConstant, scancode: Scancode, isrepeat: boolean)
   gamepadpressed: function(joystick: Joystick, button: GamepadButton)

   record graphics
      rectangle: function(mode: DrawMode, x: number, y: number, width: number, height: number)
      getWidth: function(): number
      getHeight: function(): number
      clear: function(r: number, g: number, b: number, a: number)
      setLineWidth: function(width: number)
      line: function(x1: number, y1: number, x2: number, y2: number)
      arc: function(s, x, y, c, b, a)
   end

   record audio
      setVolume: function(volume: number)
      newSource: function(filename: string, type: SourceType): Source
      play: function(source: Source)
   end

   record window
      setMode: function(width: number, height: number)
      setTitle: function(title: string)
   end

   record keyboard
      isDown: function(key: KeyConstant): boolean
   end
end
