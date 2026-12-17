// The media page's wavy progress line (after the reference cards 5 and 6 in
// ~/Pictures/notch-references/media-cards.jpg): the played part is a sine
// wave that travels while music plays and flattens when paused.
//
// wavePath(width, height, progress 0..1, amplitude px, wavelength px, phase rad)
// returns an SVG path from the left edge to the played point, centred on
// height / 2. Amplitude 0 gives a flat line.
function wavePath(width, height, progress, amplitude, wavelength, phase) {
    var mid = height / 2;
    var end = Math.max(0, Math.min(1, progress)) * width;
    var d = "M0 " + r(mid + amplitude * Math.sin(phase));
    if (end <= 0) return "M0 " + r(mid);
    var step = 2;
    for (var x = step; x < end; x += step)
        d += "L" + r(x) + " " + r(mid + amplitude * Math.sin(phase + 2 * Math.PI * x / wavelength));
    d += "L" + r(end) + " " + r(mid + amplitude * Math.sin(phase + 2 * Math.PI * end / wavelength));
    return d;
}

function r(v) { return Math.round(v * 100) / 100; }
