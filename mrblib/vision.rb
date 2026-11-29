module Vision
  class Error < StandardError; end

  def self.recognize_text(path)
    _recognize_text(path)
  end

  def self.detect_faces(path)
    parse_faces(_detect_faces(path))
  end

  def self.parse_faces(tsv)
    faces = []
    tsv.split("\n").each do |line|
      x, y, width, height, mouth_open, smile, brow, turn = line.split("\t")
      faces << { x: x.to_f, y: y.to_f, width: width.to_f, height: height.to_f,
                 mouth_open: mouth_open.to_f, smile: smile.to_f, brow: brow.to_f, turn: turn.to_f }
    end
    faces
  end

  module Camera
    def self.start(position: :front, interval_ms: 500, text_interval_ms: 2000)
      _start(position == :front, interval_ms, text_interval_ms)
    end

    def self.stop
      _stop
    end

    def self.snapshot
      state, faces, text, seq = _snapshot
      { state: state, faces: Vision.parse_faces(faces), text: text, seq: seq }
    end
  end
end
