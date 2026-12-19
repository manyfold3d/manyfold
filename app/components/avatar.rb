class Components::Avatar < Components::Base
  include Phlex::Rails::Helpers::ClassNames

  def initialize(creator:, size: nil)
    @creator = creator
    @size = size
  end

  def view_template
    classes = ["avatar"]
    classes << "avatar-lg" if @size == :large
    classes << "avatar-sm" if @size == :small
    if @creator.avatar
      img src: avatar_creator_path(@creator), class: class_names(classes)
    else
      # Bootstrap icons person-circle: https://icons.getbootstrap.com/icons/person-circle/
      svg xmlns: "http://www.w3.org/2000/svg", width: "16", height: "16", fill: "currentColor", class: class_names(classes), viewBox: "0 0 16 16" do |svg|
        svg.path d: "M11 6a3 3 0 1 1-6 0 3 3 0 0 1 6 0"
        svg.path fill_rule: "evenodd", d: "M0 8a8 8 0 1 1 16 0A8 8 0 0 1 0 8m8-7a7 7 0 0 0-5.468 11.37C3.242 11.226 4.805 10 8 10s4.757 1.225 5.468 2.37A7 7 0 0 0 8 1"
      end
    end
  end
end
