# picoruby-vision

A PicoRuby mrbgem that exposes Apple's [Vision](https://developer.apple.com/documentation/vision) framework to Ruby on macOS and iOS: text recognition (`VNRecognizeTextRequest`, Japanese and English) and face detection (`VNDetectFaceRectanglesRequest`), on image files or on a live camera.

```ruby
Vision::Camera.start(position: :front)
snap = Vision::Camera.snapshot
puts "#{snap[:faces].size} faces, text: #{snap[:text]}"
```

## Requirements

- macOS 26 or later, or iOS 26 or later
- Swift 6.3 toolchain (`swift build`)
- A PicoRuby build targeting the full mruby VM (MicroRuby). mruby/c (femtoruby) is not supported.

## API

```ruby
Vision.recognize_text(path)   # => String, one recognized line per line
Vision.detect_faces(path)     # => [{x:, y:, width:, height:, mouth_open:, smile:, brow:, turn:}, ...]

Vision::Camera.start(position: :front, interval_ms: 500, text_interval_ms: 2000)
Vision::Camera.snapshot       # => {state:, faces:, text:, seq:}
Vision::Camera.stop
```

- Face boxes are normalized to 0..1 with the origin at the lower left, as Vision reports them.
- Each face also carries four numbers from `VNDetectFaceLandmarksRequest`, in units of the face's own size: `mouth_open` (inner lip gap over mouth width), `smile` (how far the mouth corners sit above the lips' mean height, over mouth width; negative when they droop), `brow` (eyebrow height above the eyes), and `turn` (how far the nose sits from the midpoint of the eyes, over the distance between the eyes; positive when the nose is toward the right of the image). They are 0 when a landmark is missing.
- `Camera.start` returns at once. The camera runs on its own queue, detects faces every `interval_ms` and recognizes text every `text_interval_ms`, and keeps only the latest result. `snapshot` reads that result without blocking.
- `snapshot[:seq]` increases with every analyzed frame.
- `snapshot[:state]` is `"starting"`, `"running"`, `"stopped"`, `"denied"` (no camera permission), `"unavailable"` (no camera), or `"error: ..."`.
- On iOS the frames are rotated to portrait and analyzed unmirrored, so text reads correctly. A front-camera preview layer is mirrored, so an app drawing boxes over it flips them horizontally; `Camera.shared.detections()` tells Swift code whether the front camera is in use.
- Swift code in the app can attach `Camera.shared.session` to an `AVCaptureVideoPreviewLayer` and read `Camera.shared.detections()` for the face boxes, each recognized text with its box, and the analyzed frame size.

Errors:

| Class | Raised when |
|---|---|
| `ArgumentError` | the image file cannot be read |
| `Vision::Error` | the Vision request fails |

## Usage

Add the gem to your PicoRuby build configuration:

```ruby
conf.gem github: 'bash0C7/picoruby-vision', branch: 'main'
```

On a macOS host build, `mrbgem.rake` runs `swift build -c release` on `ext/PicoRubyVision` and links the static library.

### iOS

In an iOS cross build (`MRuby::CrossBuild`) the gem compiles only `src/vision.c` into `libmruby.a`. The app links the Swift glue by adding `ext/PicoRubyVision` as a local Swift package, and declares camera access, for example with XcodeGen:

```yaml
packages:
  PicoRubyVision:
    path: <gem checkout>/ext/PicoRubyVision
targets:
  App:
    dependencies:
      - package: PicoRubyVision
    settings:
      base:
        INFOPLIST_KEY_NSCameraUsageDescription: "Look for faces and text."
```

## Try it

`example/` builds a single binary against [picoruby/picoruby](https://github.com/picoruby/picoruby) with the gem from this checkout and runs it on `test/fixtures/sample_jp.png`:

```sh
cd example
rake            # clones picoruby into example/picoruby, builds, runs
PICORUBY_DIR=<picoruby checkout> rake
VISION_FACE=<image with a face> rake run
```

## License

MIT
