class Components::FileIcon < Components::Base
  def initialize(media_type:)
    @media_type = media_type
  end

  def view_template
    svg height: "100%", width: "100%", viewBox: "0 0 100 100" do |svg|
      svg.path stroke: "black", stroke_linecap: "round", stroke_width: "0.5", fill: "white", d: "
          M60,15
          h-30
          q-5,0 -5,5
          v65
          q0,5 5,5
          h40
          q5,0 5,-5
          v-55
          L60,15
        "
      svg.path stroke: "black", stroke_linecap: "round", stroke_width: "0.5", fill: "transparent", d: "
          M60,15
          v10
          q0,5 5,5
          h10
        "
      svg.text x: "50%", y: "80%", fill: "black", dominant_baseline: "middle", text_anchor: "middle", style: "font-size: 8px" do
        @media_type&.to_sym&.upcase || "?"
      end
    end
  end
end
