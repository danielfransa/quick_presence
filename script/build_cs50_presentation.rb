#!/usr/bin/env ruby

require "cgi"
require "fileutils"
require "zip"

ROOT = File.expand_path("..", __dir__)
IMAGE_DIR = File.join(ROOT, "docs", "quick_presence_prints")
OUTPUT = File.join(ROOT, "docs", "QuickPresence-CS50-Presentation.pptx")

SLIDE_W = 13_333_333
SLIDE_H = 7_500_000
BLUE = "0D6EFD"
DARK = "172033"
MUTED = "5E6A7D"
LIGHT = "F5F7FA"
WHITE = "FFFFFF"

slides = [
  {
    title: "QuickPresence",
    subtitle: "Temporary attendance lists made simple",
    meta: [
      "Daniel França",
      "GitHub: danielfransa  •  edX: daniel_fransa",
      "Araras, São Paulo, Brazil  •  September 27, 2026"
    ],
    notes: <<~TEXT
      Hello, my name is Daniel França. My GitHub username is danielfransa, and my edX username is daniel_fransa. I am from Araras, São Paulo, Brazil, and this video was recorded on September twenty-seventh, twenty twenty-six. This is QuickPresence, my CS50x final project.
    TEXT
  },
  {
    title: "The problem",
    kicker: "FAST ATTENDANCE WITHOUT EXTRA ACCOUNTS",
    bullets: [
      "Organizers often need a simple attendance list, not a full survey platform.",
      "Participants should be able to respond immediately from any device.",
      "QuickPresence combines custom fields, public links, QR codes, and exports."
    ],
    images: ["01_home.jpg"],
    notes: <<~TEXT
      QuickPresence solves a common problem in classes, meetings, workshops, and small events. Organizers need to collect attendance quickly, but participants should not need to create accounts. The application provides a focused workflow with custom fields, public links, QR codes, and downloadable results.
    TEXT
  },
  {
    title: "Organizer workflow",
    kicker: "CREATE AN ACCOUNT AND START A LIST",
    bullets: [
      "Username-based organizer accounts",
      "Clear privacy and inactivity-deletion terms",
      "A focused dashboard for managing lists"
    ],
    images: ["02_create_account.jpg", "03_organizer_dashboard.jpg"],
    notes: <<~TEXT
      Organizers create a username-based account and accept clear data-retention terms. After signing in, the dashboard keeps the experience focused on attendance lists. Accounts inactive for one hundred and twenty days are automatically deleted together with their related data.
    TEXT
  },
  {
    title: "Flexible list setup",
    kicker: "CONFIGURE THE EVENT IN MINUTES",
    bullets: [
      "Title, instructions, start time, and required end time",
      "Automatic detection of the organizer's time zone",
      "Up to five required or optional custom fields"
    ],
    images: ["04_create_list.jpg"],
    notes: <<~TEXT
      When creating a list, the organizer defines its title, instructions, availability window, and up to five custom fields. Fields can be required or optional. The browser time zone is detected automatically so that the schedule remains correct even when the server uses a different zone.
    TEXT
  },
  {
    title: "Share instantly",
    kicker: "PUBLIC LINK, QR CODE, AND PRINTABLE PDF",
    bullets: [
      "A random token protects the public route from predictable IDs",
      "Participants can open a link or scan the QR code",
      "A printable PDF supports classrooms and physical events"
    ],
    images: ["05_list_details.jpg", "08_printable_qr_pdf.jpg"],
    notes: <<~TEXT
      After saving, QuickPresence generates a public link with a random token and a QR code. The organizer can copy the link, display the code, or download a printable PDF. This makes the same list practical for online meetings, classrooms, and physical events.
    TEXT
  },
  {
    title: "Participant experience",
    kicker: "NO LOGIN REQUIRED",
    bullets: [
      "A simple public form shows only the configured fields",
      "Responses are accepted only during the active time window",
      "A confirmation page prevents accidental duplicate submissions"
    ],
    images: ["06_public_attendance_form.jpg"],
    notes: <<~TEXT
      Participants do not need an account. They open the public form, complete only the fields selected by the organizer, and submit their attendance while the list is open. A dedicated confirmation page makes the result clear and helps avoid accidental duplicate submissions.
    TEXT
  },
  {
    title: "Results, privacy, and design",
    kicker: "USEFUL DATA WITHOUT PERMANENT RETENTION",
    bullets: [
      "Responses include a server-generated timestamp",
      "Organizers can export CSV or Excel files",
      "Response data is deleted 48 hours after the list ends",
      "Built with Ruby on Rails, SQLite, Devise, and automated tests"
    ],
    images: ["07_responses_and_exports.jpg"],
    notes: <<~TEXT
      The organizer can review timestamped responses and export them as CSV or Excel files. For privacy, response data is automatically deleted forty-eight hours after the list ends. I designed the architecture and product decisions, using Ruby on Rails, SQLite, Devise, background jobs, internationalization, and automated tests. This is QuickPresence. Thank you for watching.
    TEXT
  }
]

def xml(value)
  CGI.escapeHTML(value.to_s)
end

def shape(id:, name:, x:, y:, w:, h:, text: nil, size: 20, color: DARK, bold: false,
  fill: nil, radius: false, align: "l", margin: 90_000)
  geometry = radius ? "roundRect" : "rect"
  fill_xml = fill ? %(<a:solidFill><a:srgbClr val="#{fill}"/></a:solidFill>) : "<a:noFill/>"
  line_xml = fill ? "<a:ln><a:noFill/></a:ln>" : "<a:ln><a:noFill/></a:ln>"
  body = if text
    paragraphs = Array(text).map do |line|
      %(<a:p><a:pPr algn="#{align}"/><a:r><a:rPr lang="en-US" sz="#{size * 100}" b="#{bold ? 1 : 0}"><a:solidFill><a:srgbClr val="#{color}"/></a:solidFill><a:latin typeface="Aptos"/></a:rPr><a:t>#{xml(line)}</a:t></a:r><a:endParaRPr lang="en-US" sz="#{size * 100}"/></a:p>)
    end.join
    %(<p:txBody><a:bodyPr lIns="#{margin}" rIns="#{margin}" tIns="#{margin}" bIns="#{margin}" anchor="ctr"/><a:lstStyle/>#{paragraphs}</p:txBody>)
  else
    ""
  end

  <<~XML
    <p:sp>
      <p:nvSpPr><p:cNvPr id="#{id}" name="#{xml(name)}"/><p:cNvSpPr/><p:nvPr/></p:nvSpPr>
      <p:spPr><a:xfrm><a:off x="#{x}" y="#{y}"/><a:ext cx="#{w}" cy="#{h}"/></a:xfrm><a:prstGeom prst="#{geometry}"><a:avLst/></a:prstGeom>#{fill_xml}#{line_xml}</p:spPr>
      #{body}
    </p:sp>
  XML
end

def picture(id:, rel_id:, name:, x:, y:, w:, h:)
  <<~XML
    <p:pic>
      <p:nvPicPr><p:cNvPr id="#{id}" name="#{xml(name)}"/><p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr><p:nvPr/></p:nvPicPr>
      <p:blipFill><a:blip r:embed="#{rel_id}"/><a:stretch><a:fillRect/></a:stretch></p:blipFill>
      <p:spPr><a:xfrm><a:off x="#{x}" y="#{y}"/><a:ext cx="#{w}" cy="#{h}"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom><a:ln w="12700"><a:solidFill><a:srgbClr val="D9DFE8"/></a:solidFill></a:ln></p:spPr>
    </p:pic>
  XML
end

def jpeg_dimensions(path)
  File.open(path, "rb") do |io|
    raise "Not a JPEG: #{path}" unless io.read(2) == "\xFF\xD8".b
    loop do
      byte = io.read(1)
      next unless byte == "\xFF".b
      marker = io.read(1).unpack1("C")
      next if marker == 0xFF
      length = io.read(2).unpack1("n")
      if (0xC0..0xC3).cover?(marker)
        data = io.read(5)
        height, width = data.byteslice(1, 4).unpack("nn")
        return [width, height]
      end
      io.seek(length - 2, IO::SEEK_CUR)
    end
  end
end

def fit_box(path, x, y, w, h)
  iw, ih = jpeg_dimensions(path)
  scale = [w.to_f / iw, h.to_f / ih].min
  nw = (iw * scale).round
  nh = (ih * scale).round
  [x + (w - nw) / 2, y + (h - nh) / 2, nw, nh]
end

def slide_xml(slide, index)
  shapes = []
  id = 2
  shapes << shape(id: id, name: "Background", x: 0, y: 0, w: SLIDE_W, h: SLIDE_H, fill: LIGHT)
  id += 1
  shapes << shape(id: id, name: "Accent", x: 0, y: 0, w: 190_000, h: SLIDE_H, fill: BLUE)
  id += 1

  if index.zero?
    shapes << shape(id: id, name: "Title", x: 850_000, y: 1_250_000, w: 11_600_000, h: 900_000, text: slide[:title], size: 42, color: DARK, bold: true)
    id += 1
    shapes << shape(id: id, name: "Subtitle", x: 860_000, y: 2_150_000, w: 11_550_000, h: 550_000, text: slide[:subtitle], size: 23, color: BLUE, bold: true)
    id += 1
    slide[:meta].each_with_index do |line, line_index|
      shapes << shape(id: id, name: "Meta #{line_index + 1}", x: 860_000, y: 3_250_000 + line_index * 600_000, w: 11_550_000, h: 420_000, text: line, size: line_index.zero? ? 22 : 17, color: line_index.zero? ? DARK : MUTED, bold: line_index.zero?)
      id += 1
    end
  else
    shapes << shape(id: id, name: "Title", x: 650_000, y: 300_000, w: 12_000_000, h: 620_000, text: slide[:title], size: 30, color: DARK, bold: true)
    id += 1
    shapes << shape(id: id, name: "Kicker", x: 690_000, y: 890_000, w: 11_800_000, h: 360_000, text: slide[:kicker], size: 11, color: BLUE, bold: true)
    id += 1

    image_area_x = 5_300_000
    image_area_y = 1_450_000
    image_area_w = 7_450_000
    image_area_h = 5_350_000
    bullets = slide[:bullets].map { |item| "•  #{item}" }
    shapes << shape(id: id, name: "Bullets", x: 650_000, y: 1_550_000, w: 4_250_000, h: 4_950_000, text: bullets, size: 17, color: DARK, margin: 150_000)
    id += 1

    if slide[:images].length == 1
      path = File.join(IMAGE_DIR, slide[:images].first)
      px, py, pw, ph = fit_box(path, image_area_x, image_area_y, image_area_w, image_area_h)
      shapes << picture(id: id, rel_id: "rId2", name: slide[:images].first, x: px, y: py, w: pw, h: ph)
    else
      gap = 170_000
      box_h = (image_area_h - gap) / 2
      slide[:images].each_with_index do |filename, image_index|
        path = File.join(IMAGE_DIR, filename)
        px, py, pw, ph = fit_box(path, image_area_x, image_area_y + image_index * (box_h + gap), image_area_w, box_h)
        shapes << picture(id: id, rel_id: "rId#{image_index + 2}", name: filename, x: px, y: py, w: pw, h: ph)
        id += 1
      end
    end
  end

  <<~XML
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">
      <p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>#{shapes.join}</p:spTree></p:cSld>
      <p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr>
    </p:sld>
  XML
end

def notes_xml(text)
  paragraphs = text.strip.split(/\n+/).map do |line|
    %(<a:p><a:r><a:rPr lang="en-US" sz="1200"/><a:t>#{xml(line)}</a:t></a:r><a:endParaRPr lang="en-US" sz="1200"/></a:p>)
  end.join
  <<~XML
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <p:notes xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main">
      <p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr><p:sp><p:nvSpPr><p:cNvPr id="2" name="Notes Placeholder 1"/><p:cNvSpPr txBox="1"/><p:nvPr><p:ph type="body" idx="1"/></p:nvPr></p:nvSpPr><p:spPr/><p:txBody><a:bodyPr/><a:lstStyle/>#{paragraphs}</p:txBody></p:sp></p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr>
    </p:notes>
  XML
end

renames = {
  "print_first_page.jpg" => "01_home.jpg",
  "create_account_screen.jpg" => "02_create_account.jpg",
  "first_page_after_login.jpg" => "03_organizer_dashboard.jpg",
  "creating_my_attendance.jpg" => "04_create_list.jpg",
  "detail_attendance_list_page.jpg" => "05_list_details.jpg",
  "list_to_be_register.jpg" => "06_public_attendance_form.jpg",
  "responses.jpg" => "07_responses_and_exports.jpg",
  "exemple_of_pdf_about_attendancer.jpg" => "08_printable_qr_pdf.jpg"
}

renames.each do |old_name, new_name|
  old_path = File.join(IMAGE_DIR, old_name)
  new_path = File.join(IMAGE_DIR, new_name)
  FileUtils.mv(old_path, new_path) if File.exist?(old_path) && !File.exist?(new_path)
end

missing = slides.flat_map { |slide| slide.fetch(:images, []) }.uniq.reject do |filename|
  File.exist?(File.join(IMAGE_DIR, filename))
end
abort "Missing presentation images: #{missing.join(', ')}" unless missing.empty?

content_types = <<~XML
  <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
  <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
    <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
    <Default Extension="xml" ContentType="application/xml"/>
    <Default Extension="jpg" ContentType="image/jpeg"/>
    <Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>
    <Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>
    <Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>
    <Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>
    <Override PartName="/ppt/notesMasters/notesMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.notesMaster+xml"/>
    #{slides.each_index.map { |i| %(<Override PartName="/ppt/slides/slide#{i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/><Override PartName="/ppt/notesSlides/notesSlide#{i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.notesSlide+xml"/>) }.join}
    <Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>
    <Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>
  </Types>
XML

presentation_ids = slides.each_index.map { |i| %(<p:sldId id="#{256 + i}" r:id="rId#{i + 2}"/>) }.join
presentation = <<~XML
  <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
  <p:presentation xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst><p:notesMasterIdLst><p:notesMasterId r:id="rId#{slides.length + 2}"/></p:notesMasterIdLst><p:sldIdLst>#{presentation_ids}</p:sldIdLst><p:sldSz cx="#{SLIDE_W}" cy="#{SLIDE_H}" type="screen16x9"/><p:notesSz cx="6858000" cy="9144000"/><p:defaultTextStyle/></p:presentation>
XML

presentation_rels = slides.each_index.map do |i|
  %(<Relationship Id="rId#{i + 2}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide#{i + 1}.xml"/>)
end.join
presentation_rels = <<~XML
  <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
  <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/>#{presentation_rels}<Relationship Id="rId#{slides.length + 2}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/notesMaster" Target="notesMasters/notesMaster1.xml"/></Relationships>
XML

slide_master = <<~XML
  <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
  <p:sldMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree></p:cSld><p:clrMap accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" bg1="lt1" bg2="lt2" folHlink="folHlink" hlink="hlink" tx1="dk1" tx2="dk2"/><p:sldLayoutIdLst><p:sldLayoutId id="1" r:id="rId1"/></p:sldLayoutIdLst><p:txStyles><p:titleStyle/><p:bodyStyle/><p:otherStyle/></p:txStyles></p:sldMaster>
XML

slide_layout = <<~XML
  <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
  <p:sldLayout xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" type="blank"><p:cSld name="Blank"><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>
XML

theme = <<~XML
  <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
  <a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="QuickPresence"><a:themeElements><a:clrScheme name="QuickPresence"><a:dk1><a:srgbClr val="172033"/></a:dk1><a:lt1><a:srgbClr val="FFFFFF"/></a:lt1><a:dk2><a:srgbClr val="5E6A7D"/></a:dk2><a:lt2><a:srgbClr val="F5F7FA"/></a:lt2><a:accent1><a:srgbClr val="0D6EFD"/></a:accent1><a:accent2><a:srgbClr val="198754"/></a:accent2><a:accent3><a:srgbClr val="6F42C1"/></a:accent3><a:accent4><a:srgbClr val="FD7E14"/></a:accent4><a:accent5><a:srgbClr val="0DCAF0"/></a:accent5><a:accent6><a:srgbClr val="DC3545"/></a:accent6><a:hlink><a:srgbClr val="0D6EFD"/></a:hlink><a:folHlink><a:srgbClr val="6F42C1"/></a:folHlink></a:clrScheme><a:fontScheme name="Aptos"><a:majorFont><a:latin typeface="Aptos Display"/></a:majorFont><a:minorFont><a:latin typeface="Aptos"/></a:minorFont></a:fontScheme><a:fmtScheme name="QuickPresence"><a:fillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:fillStyleLst><a:lnStyleLst><a:ln w="12700"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln></a:lnStyleLst><a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle></a:effectStyleLst><a:bgFillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:bgFillStyleLst></a:fmtScheme></a:themeElements></a:theme>
XML

notes_master = <<~XML
  <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
  <p:notesMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree></p:cSld><p:clrMap accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" bg1="lt1" bg2="lt2" folHlink="folHlink" hlink="hlink" tx1="dk1" tx2="dk2"/><p:notesStyle/></p:notesMaster>
XML

FileUtils.rm_f(OUTPUT)
Zip::File.open(OUTPUT, create: true) do |zip|
  entries = {
    "[Content_Types].xml" => content_types,
    "_rels/.rels" => %(<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/><Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/></Relationships>),
    "docProps/core.xml" => %(<?xml version="1.0" encoding="UTF-8" standalone="yes"?><cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" xmlns:dcmitype="http://purl.org/dc/dcmitype/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><dc:title>QuickPresence — CS50x Final Project</dc:title><dc:creator>Daniel França</dc:creator><dc:description>Three-minute CS50x final project presentation</dc:description><dcterms:created xsi:type="dcterms:W3CDTF">2026-09-27T00:00:00Z</dcterms:created></cp:coreProperties>),
    "docProps/app.xml" => %(<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties" xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes"><Application>Microsoft Office PowerPoint</Application><PresentationFormat>Widescreen</PresentationFormat><Slides>#{slides.length}</Slides><Notes>#{slides.length}</Notes></Properties>),
    "ppt/presentation.xml" => presentation,
    "ppt/_rels/presentation.xml.rels" => presentation_rels,
    "ppt/slideMasters/slideMaster1.xml" => slide_master,
    "ppt/slideMasters/_rels/slideMaster1.xml.rels" => %(<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/></Relationships>),
    "ppt/slideLayouts/slideLayout1.xml" => slide_layout,
    "ppt/slideLayouts/_rels/slideLayout1.xml.rels" => %(<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/></Relationships>),
    "ppt/theme/theme1.xml" => theme,
    "ppt/notesMasters/notesMaster1.xml" => notes_master,
    "ppt/notesMasters/_rels/notesMaster1.xml.rels" => %(<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/></Relationships>)
  }

  slides.each_with_index do |slide, index|
    slide_number = index + 1
    entries["ppt/slides/slide#{slide_number}.xml"] = slide_xml(slide, index)
    image_rels = slide.fetch(:images, []).each_with_index.map do |filename, image_index|
      %(<Relationship Id="rId#{image_index + 2}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/#{filename}"/>)
    end.join
    entries["ppt/slides/_rels/slide#{slide_number}.xml.rels"] = %(<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>#{image_rels}<Relationship Id="rId#{slide.fetch(:images, []).length + 2}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/notesSlide" Target="../notesSlides/notesSlide#{slide_number}.xml"/></Relationships>)
    entries["ppt/notesSlides/notesSlide#{slide_number}.xml"] = notes_xml(slide[:notes])
    entries["ppt/notesSlides/_rels/notesSlide#{slide_number}.xml.rels"] = %(<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/notesMaster" Target="../notesMasters/notesMaster1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="../slides/slide#{slide_number}.xml"/></Relationships>)
  end

  entries.each do |name, contents|
    zip.get_output_stream(name) { |stream| stream.write(contents) }
  end

  slides.flat_map { |slide| slide.fetch(:images, []) }.uniq.each do |filename|
    zip.add("ppt/media/#{filename}", File.join(IMAGE_DIR, filename))
  end
end

puts "Created #{OUTPUT}"
