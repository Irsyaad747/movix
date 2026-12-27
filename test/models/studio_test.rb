require "test_helper"

class StudioTest < ActiveSupport::TestCase
  test "studio name must be unique per location" do
    duplicate = Studio.new(name: studios(:setiabudi).name, location: "Setiabudi", capacity: 50)
    assert_not duplicate.valid?
    assert duplicate.errors[:name].any?
  end

  test "same name is allowed in a different location" do
    studio = Studio.new(name: studios(:setiabudi).name, location: "Blok M", capacity: 50)
    assert studio.valid?
  end

  test "requires location and positive capacity" do
    studio = Studio.new(name: "Studio X", location: "", capacity: 0)
    assert_not studio.valid?
    assert studio.errors[:location].any?
    assert studio.errors[:capacity].any?
  end
end
