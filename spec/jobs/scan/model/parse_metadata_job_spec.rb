require "rails_helper"
require "support/mock_directory"

RSpec.describe Scan::Model::ParseMetadataJob do
  context "with a simple model folder" do
    let(:model) { create(:model) }

    before do
      create(:model_file, model: model, filename: "part_1.lys")
      create(:model_file, model: model, filename: "part_2.obj")
    end

    it "sets the preview file to the first renderable scanned file by default" do
      expect { described_class.perform_now(model.id) }
        .to change { model.reload.preview_file&.filename }.to("part_2.obj")
    end

    it "queues up check for model problems once complete" do
      expect { described_class.perform_now(model.id) }
        .to have_enqueued_job(Scan::Model::CheckForProblemsJob).with(model.id).once
    end
  end

  it "raises exception if model ID is not found" do
    expect { described_class.perform_now(nil) }
      .to raise_error(ActiveRecord::RecordNotFound)
  end

  context "when generating tags from folder name" do
    before do
      allow(SiteSettings).to receive(:model_tags_tag_model_directory_name).and_return(true)
    end

    it "preserves existing tags" do
      model = create(:model, path: "/library1/stuff/testing")
      described_class.perform_now(model.id)
      expect(model.tag_list).to include "!new"
    end

    context "without stop word filtering" do
      before do
        allow(SiteSettings).to receive(:model_tags_filter_stop_words).and_return(false)
      end

      it "skips single letter tags" do
        model = create(:model, path: "/library1/stuff/a")
        described_class.perform_now(model.id)
        expect(model.tag_list).not_to include("a")
      end

      it "generates tag from whitespace delimited file names" do
        model = create(:model, path: "/library1/stuff/this is a fantasy model", tags: [])
        described_class.perform_now(model.id)
        model.reload
        expect(model.tag_list).to include("this", "is", "fantasy", "model")
      end

      it "generates tag from underscore delimited file names" do
        model = create(:model, path: "/library1/stuff/this_is_a_fantasy_model")
        described_class.perform_now(model.id)
        model.reload
        expect(model.tag_list).to include("this", "is", "fantasy", "model")
      end

      it "generates tag from plus delimited file names" do
        model = create(:model, path: "/library1/stuff/this+is+a+fantasy+model")
        described_class.perform_now(model.id)
        model.reload
        expect(model.tag_list).to include("this", "is", "fantasy", "model")
      end

      it "generates tag from hyphen delimited file names" do
        model = create(:model, path: "/library1/stuff/this-is-a-fantasy-model")
        described_class.perform_now(model.id)
        model.reload
        expect(model.tag_list).to include("this", "is", "fantasy", "model")
      end
    end

    context "with stop word filtering" do
      before do
        allow(SiteSettings).to receive_messages(
          model_tags_stop_words_locale: "en",
          model_tags_filter_stop_words: true,
          model_tags_custom_stop_words: ["chicken"]
        )
      end

      it "filters custom stop words" do
        model = create(:model, path: "/library1/stuff/this-is-a-scifi-chicken-model")
        described_class.perform_now(model.id)
        expect(model.reload.tag_list).not_to include("chicken")
      end
    end
  end

  context "when parsing from template and folder name" do
    let(:library) { create(:library, parse_metadata_from_path: true, path_template: "{creator}/{tags}/{modelName}{modelId}") }
    let(:model) { create(:model, path: "/creator/tag1/tag2/model-name", tag_list: ["existing", "tags"], library: library) }

    before do
      allow(SiteSettings).to receive_messages(
        model_tags_tag_model_directory_name: true,
        model_tags_auto_tag_new: "!new"
      )
      described_class.perform_now(model.id)
      model.reload
    end

    it "includes tags parsed from folder name" do
      expect(model.tag_list).to include("model", "name")
    end

    it "includes tags parsed from path" do
      expect(model.tag_list).to include("tag1", "tag2")
    end

    it "preserves pre-existing tags" do
      expect(model.tag_list).to include("existing", "tags")
    end

    it "doesn't add auto-new tag" do
      expect(model.tag_list).not_to include("!new")
    end

    it "includes creator info parsed from path" do
      expect(model.creator.name).to include("Creator")
    end
  end

  context "when parsing with a path template" do
    let(:library) { create(:library, parse_metadata_from_path: true) }
    let(:model) { create(:model, path: "/library-1/stuff/tags/are/greedy/model-name", library: library) }

    before do
      allow(SiteSettings).to receive_messages(
        model_tags_tag_model_directory_name: false,
        model_tags_auto_tag_new: nil,
        model_tags_filter_stop_words: false
      )
    end

    it "preserves existing tags" do
      allow(library).to receive(:path_template).and_return("{tags}/{modelName}{modelId}")
      described_class.perform_now(model.id)
      model.reload
      expect(model.tag_list).to include "!new"
    end

    it "parses tags" do
      library.update!(path_template: "{tags}/{modelName}{modelId}")
      described_class.perform_now(model.id)
      model.reload
      expect(model.tag_list).to include("library-1", "stuff", "tags", "are", "greedy")
      expect(model.tag_list).not_to include("library 1")
    end

    it "parses creator" do
      library.update!(path_template: "{creator}/{modelName}{modelId}")
      described_class.perform_now(model.id)
      model.reload
      expect(model.creator.name).to eq "Greedy"
    end

    it "parses collection" do
      library.update!(path_template: "{collection}/{modelName}{modelId}")
      described_class.perform_now(model.id)
      model.reload
      expect(model.collections.map(&:name)).to include "Greedy"
    end

    it "parses everything at once" do # rubocop:todo RSpec/MultipleExpectations, RSpec/ExampleLength
      library.update!(path_template: "{creator}/{collection}/{tags}/{modelName}{modelId}")
      described_class.perform_now(model.id)
      model.reload
      expect(model.creator.name).to eq "Library 1"
      expect(model.collections.map(&:name)).to include "Stuff"
      expect(model.tag_list).to include("tags", "are", "greedy")
    end

    it "ignores extra path components" do # rubocop:todo RSpec/MultipleExpectations, RSpec/ExampleLength
      library.update!(path_template: "{creator}/{modelName}{modelId}")
      described_class.perform_now(model.id)
      model.reload
      expect(model.creator.name).to eq "Greedy"
      expect(model.collections).to be_empty
      expect(model.tag_list).to contain_exactly("!new")
    end

    it "handles a completely empty template" do # rubocop:todo RSpec/MultipleExpectations, RSpec/ExampleLength
      # This isn't possible due to validation, but we check it doesn't break anything just in case
      library.path_template = ""
      library.save(validate: false)
      described_class.perform_now(model.id)
      model.reload
      expect(model.creator).to be_nil
      expect(model.collections).to be_empty
      expect(model.tag_list).to contain_exactly("!new")
    end

    it "removes stop words from tag lists" do # rubocop:todo RSpec/ExampleLength
      allow(SiteSettings).to receive_messages(
        model_tags_stop_words_locale: "en",
        model_tags_filter_stop_words: true,
        model_tags_custom_stop_words: ["stuff"]
      )
      described_class.perform_now(model.id)
      expect(model.tag_list).not_to include "stuff"
    end
  end

  context "when parsing creator out of a path" do
    let(:library) { create(:library, path_template: "{creator}/{modelName}", parse_metadata_from_path: true) }

    it "creates a new creator from a human name if there's no match" do # rubocop:todo RSpec/MultipleExpectations
      model = create(:model, path: "Bruce Wayne/model-name", library: library)
      described_class.perform_now(model.id)
      model.reload
      expect(model.creator.name).to eq "Bruce Wayne"
      expect(model.creator.slug).to eq "bruce-wayne"
    end

    it "creates a new creator from a slug if there's no match" do # rubocop:todo RSpec/MultipleExpectations
      model = create(:model, path: "bruce-wayne/model-name", library: library)
      described_class.perform_now(model.id)
      model.reload
      expect(model.creator.name).to eq "Bruce Wayne"
      expect(model.creator.slug).to eq "bruce-wayne"
    end

    context "with an existing creator" do
      let!(:creator) { create(:creator, name: "Bruce Wayne", slug: "bruce-wayne") }

      it "matches safe path components" do
        model = create(:model, path: "bruce-wayne/model-name", library: library)
        described_class.perform_now(model.id)
        model.reload
        expect(model.creator).to eq creator
      end

      it "matches unsafe path components" do
        model = create(:model, path: "Bruce Wayne/model-name", library: library)
        described_class.perform_now(model.id)
        model.reload
        expect(model.creator).to eq creator
      end
    end

    context "with a creator already assigned" do
      let(:library) { create(:library, path_template: "{creator}/{collection}/{modelName}", parse_metadata_from_path: true) }
      let(:model) { create(:model, path: "bruce-wayne/toys/model-name", creator: create(:creator, name: "Existing"), library: library) }

      before do
        allow(library).to receive_messages(
          path_template: "{creator}/{collection}/{modelName}",
          parse_metadata_from_path: true
        )
      end

      it "doesn't overwrite existing creator" do
        expect { described_class.perform_now(model.id) }.not_to change { model.reload.creator }
      end

      it "sets collection" do
        expect { described_class.perform_now(model.id) }.to change { model.reload.collections }
      end

      it "sets name" do
        expect { described_class.perform_now(model.id) }.to change { model.reload.name }
      end
    end
  end

  context "when parsing collection out of a path" do
    let(:library) { create(:library, path_template: "{collection}/{modelName}", parse_metadata_from_path: true) }

    it "creates a new collection from a human name if there's no match" do # rubocop:todo RSpec/MultipleExpectations
      model = create(:model, path: "Wonderful Toys/model-name", library: library)
      described_class.perform_now(model.id)
      model.reload
      expect(model.collections.first.name).to eq "Wonderful Toys"
      expect(model.collections.first.slug).to eq "wonderful-toys"
    end

    it "leaves existing collections in place" do # rubocop:todo RSpec/MultipleExpectations
      model = create(:model, :with_collection, path: "Wonderful Toys/model-name", library: library)
      expect { described_class.perform_now(model.id) }.to change(model.reload.collections, :count).from(1).to(2)
    end

    it "creates a new collection from a slug if there's no match" do # rubocop:todo RSpec/MultipleExpectations
      model = create(:model, path: "wonderful-toys/model-name", library: library)
      described_class.perform_now(model.id)
      model.reload
      expect(model.collections.first.name).to eq "Wonderful Toys"
      expect(model.collections.first.slug).to eq "wonderful-toys"
    end

    context "with an existing collection" do
      let!(:collection) { create(:collection, name: "Wonderful Toys", slug: "wonderful-toys") }

      it "matches safe path components" do
        model = create(:model, path: "wonderful-toys/model-name", library: library)
        described_class.perform_now(model.id)
        model.reload
        expect(model.collections).to include collection
      end

      it "matches unsafe path components" do
        model = create(:model, path: "Wonderful Toys/model-name", library: library)
        described_class.perform_now(model.id)
        model.reload
        expect(model.collections).to include collection
      end
    end

    context "with a creator already assigned" do
      let(:library) { create(:library, path_template: "{creator}/{collection}/{modelName}", parse_metadata_from_path: true) }
      let(:model) { create(:model, path: "bruce-wayne/toys/model-name", collections: [create(:collection, name: "Existing")], library: library) }

      it "sets creator" do
        expect { described_class.perform_now(model.id) }.to change { model.reload.creator }
      end

      it "combines collections" do
        expect { described_class.perform_now(model.id) }.to change { model.collections.count }.from(1).to(2)
      end

      it "sets name" do
        expect { described_class.perform_now(model.id) }.to change { model.reload.name }
      end
    end
  end

  it "discards model ID and doesn't include it in model name" do # rubocop:todo RSpec/MultipleExpectations
    library = create(:library, path_template: "{modelName}{modelId}", parse_metadata_from_path: true)
    model = create(:model, path: "model-name#1234", library: library)
    described_class.perform_now(model.id)
    model.reload
    expect(model.name).to eq "Model Name"
  end

  it "handles paths matching a complex templates" do # rubocop:todo RSpec/ExampleLength, RSpec/MultipleExpectations
    library = create(:library, path_template: "{tags}/{creator} - {modelName}{modelId}", parse_metadata_from_path: true)
    model = create(:model, path: "human/wizard/bruce-wayne - model-name#1234", library: library)
    described_class.perform_now(model.id)
    model.reload
    expect(model.name).to eq "Model Name"
    expect(model.creator.name).to eq "Bruce Wayne"
    expect(model.tag_list).to include("human", "wizard")
  end

  context "when loading data from datapackage" do
    let(:model) { create(:model, links_attributes: []) }

    before do
      allow(model).to receive(:datapackage_content).and_return({
        "links" => [
          {
            "path" => "https://thingiverse.com/thing:1234",
            "text" => "anchor text"
          }
        ],
        "contributors" => [
          {
            "title" => "Floppy",
            "path" => "https://manyfold.floppy.org.uk/creators/floppy",
            "roles" => ["creator"]
          }
        ],
        "collections" => [
          {
            "title" =>	"Superheroes",
            "path" => "https://manyfold.floppy.org.uk/collections/abc123",
            "caption"	=> "this is the caption",
            "description"	=> "longer description"
          }
        ]
      })
      allow(Model).to receive(:find).with(model.id).and_return(model)
    end

    it "adds links" do
      expect { described_class.perform_now(model.id) }.to change { model.links.count }.from(0).to(1)
    end

    it "parses link url correctly" do
      described_class.perform_now(model.id)
      expect(model.links.first.url).to eq "https://thingiverse.com/thing:1234"
    end

    it "parses link text correctly" do
      described_class.perform_now(model.id)
      expect(model.links.first.text).to eq "anchor text"
    end

    it "does not duplicate links" do
      # Parse twice so we might duplicate the links
      described_class.perform_now(model.id)
      expect { described_class.perform_now(model.id) }.not_to change { model.links.count }
    end

    it "creates a creator" do
      expect { described_class.perform_now(model.id) }.to change(Creator, :count).by(1)
    end

    it "sets creator" do
      described_class.perform_now(model.id)
      expect(model.creator.name).to eq "Floppy"
    end

    it "creates a collection" do
      expect { described_class.perform_now(model.id) }.to change(Collection, :count).by(1)
    end

    it "sets collection" do
      described_class.perform_now(model.id)
      expect(model.collections.map(&:name)).to include "Superheroes"
    end

    it "doesn't duplicate existing creator" do
      create(:creator, name: "Floppy")
      expect { described_class.perform_now(model.id) }.not_to change(Creator, :count)
    end

    it "matches existing creator" do
      creator = create(:creator, name: "Floppy")
      described_class.perform_now(model.id)
      expect(model.creator).to eq creator
    end

    it "doesn't duplicate existing collection" do
      create(:collection, name: "Superheroes")
      expect { described_class.perform_now(model.id) }.not_to change(Collection, :count)
    end

    it "matches existing collection" do
      collection = create(:collection, name: "Superheroes")
      described_class.perform_now(model.id)
      expect(model.collections).to include collection
    end

    it "loads multiple collections"
  end

  context "when loading information from README" do
    let(:model) { create(:model, notes: nil) }
    let(:readme) { create(:model_file, model: model) }

    context "with nothing in datapackage" do
      before do
        allow(Model).to receive(:find).with(model.id).and_return(model)
        allow(model).to receive_messages(
          model_files: instance_double(ActiveRecord::Relation, find_by: readme),
          valid_preview_files: [],
          datapackage_content: nil
        )
        allow(readme).to receive(:attachment).and_return class_double(File, read: "new content")
      end

      it "adds content to notes field" do
        expect { described_class.perform_now(model.id) }.to change { model.reload.notes }.from(nil).to("new content")
      end
    end

    context "with description in datapackage" do
      before do
        allow(Model).to receive(:find).with(model.id).and_return(model)
        allow(model).to receive_messages(
          model_files: instance_double(ActiveRecord::Relation, find_by: readme),
          valid_preview_files: [],
          datapackage_content: {"description" => "from datapackage"}
        )
        allow(readme).to receive(:attachment).and_return class_double(File, read: "from readme")
      end

      it "prefers notes from README" do
        expect { described_class.perform_now(model.id) }.to change { model.reload.notes }.from(nil).to("from readme")
      end
    end

    context "with tags in datapackage" do
      before do
        allow(Model).to receive(:find).with(model.id).and_return(model)
        allow(model).to receive_messages(
          model_files: instance_double(ActiveRecord::Relation, find_by: nil),
          valid_preview_files: [],
          datapackage_content: {"keywords" => ["test", "datapackage"]}
        )
      end

      it "merges tags from datapackage" do
        expect { described_class.perform_now(model.id) }.to change { model.reload.tag_list }.from(["!new"]).to(["!new", "test", "datapackage"])
      end
    end

    context "with already-set notes" do
      before do
        model.update!(notes: "already set")
        allow(Model).to receive(:find).with(model.id).and_return(model)
        allow(model).to receive_messages(
          model_files: instance_double(ActiveRecord::Relation, find_by: readme),
          valid_preview_files: [],
          datapackage_content: nil
        )
        allow(readme).to receive(:attachment).and_return class_double(File, read: "from readme")
      end

      it "does not overwrite existing notes" do
        expect { described_class.perform_now(model.id) }.not_to change { model.reload.notes }
      end
    end
  end

  context "when loading information from a Thingiverse ASCII-art README" do
    let(:content) {
      <<~EOF
                           .:                     :,
        ,:::::::: ::`      :::                   :::
        ,:::::::: ::`      :::                   :::
        .,,:::,,, ::`.:,   ... .. .:,     .:. ..`... ..`   ..   .:,    .. ::  .::,     .:,`
           ,::    :::::::  ::, :::::::  `:::::::.,:: :::  ::: .::::::  ::::: ::::::  .::::::
           ,::    :::::::: ::, :::::::: ::::::::.,:: :::  ::: :::,:::, ::::: ::::::, ::::::::
           ,::    :::  ::: ::, :::  :::`::.  :::.,::  ::,`::`:::   ::: :::  `::,`   :::   :::
           ,::    ::.  ::: ::, ::`  :::.::    ::.,::  :::::: ::::::::: ::`   :::::: :::::::::
           ,::    ::.  ::: ::, ::`  :::.::    ::.,::  .::::: ::::::::: ::`    :::::::::::::::
           ,::    ::.  ::: ::, ::`  ::: ::: `:::.,::   ::::  :::`  ,,, ::`  .::  :::.::.  ,,,
           ,::    ::.  ::: ::, ::`  ::: ::::::::.,::   ::::   :::::::` ::`   ::::::: :::::::.
           ,::    ::.  ::: ::, ::`  :::  :::::::`,::    ::.    :::::`  ::`   ::::::   :::::.
                                        ::,  ,::                               ``
                                        ::::::::
                                         ::::::
                                          `,,`


        http://www.thingiverse.com/thing:1234567
        Test Model by example creator is licensed under the Creative Commons - Attribution - Non-Commercial - Share Alike license.
        http://creativecommons.org/licenses/by-nc-sa/3.0/

        # Summary

        This is a test model
      EOF
    }
    let(:model) { create(:model, notes: nil) }
    let(:readme) { create(:model_file, model: model) }

    context "with nothing in datapackage" do
      before do
        allow(Model).to receive(:find).with(model.id).and_return(model)
        allow(model).to receive_messages(
          model_files: instance_double(ActiveRecord::Relation, find_by: readme),
          valid_preview_files: [],
          datapackage_content: nil
        )
        allow(readme).to receive(:attachment).and_return class_double(File, read: content)
        described_class.perform_now(model.id)
        model.reload
      end

      it "sets name" do
        expect(model.name).to eq "Test Model"
      end

      it "adds summary section to notes field" do
        expect(model.notes).to eq "This is a test model"
      end

      it "adds thingiverse link" do
        expect(model.links.last.url).to eq "http://www.thingiverse.com/thing:1234567"
      end

      it "sets creator" do
        expect(model.creator.name).to eq "Example Creator"
      end

      it "sets license" do
        expect(model.license).to eq "CC-BY-NC-SA-3.0"
      end
    end
  end

  context "when loading information from a simple Thingiverse README" do
    let(:content) {
      <<~EOF
        Test Model by example creator on Thingiverse: http://www.thingiverse.com/thing:1234567
      EOF
    }
    let(:model) { create(:model, notes: nil) }
    let(:readme) { create(:model_file, model: model) }

    context "with nothing in datapackage" do
      before do
        allow(Model).to receive(:find).with(model.id).and_return(model)
        allow(model).to receive_messages(
          model_files: instance_double(ActiveRecord::Relation, find_by: readme),
          valid_preview_files: [],
          datapackage_content: nil
        )
        allow(readme).to receive(:attachment).and_return class_double(File, read: content)
        described_class.perform_now(model.id)
        model.reload
      end

      it "sets name" do
        expect(model.name).to eq "Test Model"
      end

      it "adds thingiverse link" do
        expect(model.links.last.url).to eq "http://www.thingiverse.com/thing:1234567"
      end

      it "sets creator" do
        expect(model.creator.name).to eq "Example Creator"
      end
    end
  end

  context "when loading information from a simple Thingiverse README including Go string errors" do
    let(:content) {
      <<~EOF
        {Test Model %!S(Bool=True)} by {example creator %!s(bool=true)} on Thingiverse: http://www.thingiverse.com/thing:1234567
      EOF
    }
    let(:model) { create(:model, notes: nil) }
    let(:readme) { create(:model_file, model: model) }

    context "with nothing in datapackage" do
      before do
        allow(Model).to receive(:find).with(model.id).and_return(model)
        allow(model).to receive_messages(
          model_files: instance_double(ActiveRecord::Relation, find_by: readme),
          valid_preview_files: [],
          datapackage_content: nil
        )
        allow(readme).to receive(:attachment).and_return class_double(File, read: content)
        described_class.perform_now(model.id)
        model.reload
      end

      it "sets name" do
        expect(model.name).to eq "Test Model"
      end

      it "sets creator" do
        expect(model.creator.name).to eq "Example Creator"
      end
    end
  end
end
