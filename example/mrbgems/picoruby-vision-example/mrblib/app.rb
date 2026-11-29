image = ENV["VISION_IMAGE"]
text = Vision.recognize_text(image)
puts "text:  #{text.split("\n").join(" / ")}"
raise "OCR did not read rb-vision-mac" unless text.include?("rb-vision-mac")

faces = Vision.detect_faces(image)
puts "faces: #{faces.size} in the text image"
raise "expected no face in the text image" unless faces.empty?

begin
  Vision.detect_faces("/nonexistent/missing.png")
  raise "expected ArgumentError for a missing image"
rescue ArgumentError => e
  puts "error: #{e.message}"
end

face_image = ENV["VISION_FACE"]
if face_image
  faces = Vision.detect_faces(face_image)
  puts "faces: #{faces.inspect}"
  raise "expected a face in VISION_FACE" if faces.empty?
end

puts "camera: #{Vision::Camera.snapshot.inspect}"
puts "ok"
