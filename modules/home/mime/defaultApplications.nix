{ lib, config, ... }:
let
  formats = {
    webFormats = [
      "x-scheme-handler/http"
      "x-scheme-handler/https"
      "text/html"
      "application/xhtml+xml"
      "application/x-extension-htm"
      "application/x-extension-html"
      "application/x-extension-shtml"
      "application/x-extension-xhtml"
      "application/x-extension-xht"
    ];
    imageFormats = map (f: "image/${f}") [
      "jpeg"
      "bmp"
      "gif"
      "jpg"
      "pjpeg"
      "png"
      "tiff"
      "x-bmp"
      "x-gray"
      "x-icb"
      "x-ico"
      "x-png"
      "x-portable-anymap"
      "x-portable-bitmap"
      "x-portable-graymap"
      "x-portable-pixmap"
      "x-xbitmap"
      "x-xpixmap"
      "x-pcx"
      "x-icns"
      "svg+xml"
      "svg+xml-compressed"
      "vnd.wap.wbmp"
      "webp"
    ];
    archiveFormats = map (f: "application/${f}") [
      "x-tar"
      "x-7z-compressed"
      "x-rar-compressed"
      "x-gtar"
      "zip"
    ];
    audioFormats = map (f: "audio/${f}") [
      "x-vorbis+ogg"
      "ogg"
      "vorbis"
      "x-vorbis"
      "x-speex"
      "opus"
      "flac"
      "x-flac"
      "x-ms-asf"
      "x-ms-asx"
      "x-ms-wax"
      "x-ms-wma"
      "x-pn-windows-acm"
      "vnd.rn-realaudio"
      "x-pn-realaudio"
      "x-pn-realaudio-plugin"
      "x-real-audio"
      "x-realaudio"
      "mpeg"
      "mpg"
      "mp1"
      "mp2"
      "mp3"
      "x-mp1"
      "x-mp2"
      "x-mp3"
      "x-mpeg"
      "x-mpg"
      "aac"
      "m4a"
      "mp4"
      "x-m4a"
      "x-aac"
      "x-matroska"
      "webm"
      "3gpp"
      "3gpp2"
      "AMR"
      "AMR-WB"
      "mpegurl"
      "x-mpegurl"
      "scpls"
      "x-scpls"
      "dv"
      "x-aiff"
      "x-pn-aiff"
      "wav"
      "x-pn-au"
      "x-pn-wav"
      "x-wav"
      "x-adpcm"
      "ac3"
      "eac3"
      "vnd.dts"
      "vnd.dts.hd"
      "vnd.dolby.heaac.1"
      "vnd.dolby.heaac.2"
      "vnd.dolby.mlp"
      "basic"
      "midi"
      "x-ape"
      "x-gsm"
      "x-musepack"
      "x-tta"
      "x-wavpack"
      "x-shorten"
      "x-it"
      "x-mod"
      "x-s3m"
      "x-xm"
    ];
    videoFormats = map (f: "video/${f}") [
      "x-ogm+ogg"
      "ogg"
      "x-ogm"
      "x-theora+ogg"
      "x-theora"
      "x-ms-asf"
      "x-ms-asf-plugin"
      "x-ms-asx"
      "x-ms-wm"
      "x-ms-wmv"
      "x-ms-wmx"
      "x-ms-wvx"
      "x-msvideo"
      "divx"
      "msvideo"
      "vnd.divx"
      "avi"
      "x-avi"
      "vnd.rn-realvideo"
      "mp2t"
      "mpeg"
      "mpeg-system"
      "x-mpeg"
      "x-mpeg2"
      "x-mpeg-system"
      "mp4"
      "mp4v-es"
      "x-m4v"
      "quicktime"
      "x-matroska"
      "webm"
      "3gp"
      "3gpp"
      "3gpp2"
      "vnd.mpegurl"
      "dv"
      "x-anim"
      "x-nsv"
      "fli"
      "flv"
      "x-flc"
      "x-fli"
      "x-flv"
    ];
    wordFormats = map (f: "application/${f}") [
      "msword"
      "vnd.openxmlformats-officedocument.wordprocessingml.document"
      "vnd.openxmlformats-officedocument.wordprocessingml.template"
      "vnd.ms-word.document.macroEnabled.12"
      "vnd.ms-word.template.macroEnabled.12"
    ];
    excelFormats = map (f: "application/${f}") [
      "vnd.ms-excel"
      "vnd.openxmlformats-officedocument.spreadsheetml.sheet"
      "vnd.openxmlformats-officedocument.spreadsheetml.template"
      "vnd.ms-excel.sheet.macroEnabled.12"
      "vnd.ms-excel.template.macroEnabled.12"
      "vnd.ms-excel.addin.macroEnabled.12"
      "vnd.ms-excel.sheet.binary.macroEnabled.12"
    ];
    pptFormats = map (f: "application/${f}") [
      "vnd.ms-powerpoint"
      "vnd.openxmlformats-officedocument.presentationml.presentation"
      "vnd.openxmlformats-officedocument.presentationml.template"
      "vnd.openxmlformats-officedocument.presentationml.slideshow"
      "vnd.ms-powerpoint.addin.macroEnabled.12"
      "vnd.ms-powerpoint.presentation.macroEnabled.12"
      "vnd.ms-powerpoint.template.macroEnabled.12"
      "vnd.ms-powerpoint.slideshow.macroEnabled.12"
    ];
    explorerFormats = [
      "inode/directory"
      "x-scheme-handler/file"
    ];
    mailFormats = [
      "x-scheme-handler/mailto"
    ];
    markdownFormats = [
      "text/markdown"
      "text/x-markdown"
    ];
    ebookFormats = [
      "application/epub+zip"
      "application/x-mobipocket-ebook"
      "application/vnd.amazon.ebook"
      "application/vnd.amazon.mobi8-ebook"
      "application/x-fictionbook+xml"
      "application/vnd.comicbook+zip"
    ];
  };

  cfg = config.funkcia.hm.xdg.mime.defaultApplications;
in
{
  options.funkcia.hm.xdg.mime.defaultApplications = lib.attrsets.mapAttrs (
    name: value:
    lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = ''
        default applications for these MIME:
        ${builtins.concatStringsSep "\n- " value}
      '';
    }
  ) formats;

  config.xdg.mimeApps = {
    enable = true;
    defaultApplications = lib.pipe cfg [
      lib.attrsets.attrsToList
      (map ({ name, value }: map (format: lib.nameValuePair format value) formats.${name}))
      builtins.concatLists
      lib.attrsets.listToAttrs
    ];
  };
}
