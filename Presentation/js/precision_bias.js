
(function() {

// --------------------------------------------------
// 1. Set dimensions and positions
// --------------------------------------------------

const width = 1000;
const height = 400;
const padding = 20;

// Dimensions of each of the four panels
const panel_width = (width - (3 * padding)) / 2;
const panel_height = (height - (3 * padding)) / 2;

const centres = [
    {
        x: padding + (0.5 * panel_width),
        y: padding + (0.5 * panel_height),
        title: "Precise & Unbiased",
        precision: 8, biasX: 0, biasY: 0
    },
    {
        x: (2 * padding) + (1.5 * panel_width),
        y: padding + (0.5 * panel_height),
        title: "Precise & Biased",
        precision: 8, biasX: 38, biasY: 30
    },
    {
        x: padding + (0.5 * panel_width),
        y: (2 * padding) + (1.5 * panel_height),
        title: "Imprecise & Unbiased",
        precision: 20, biasX: 0, biasY: 0
    },
    {
        x: (2 * padding) + (1.5 * panel_width),
        y: (2 * padding) + (1.5 * panel_height),
        title: "Imprecise & Biased",
        precision: 20, biasX: 38, biasY: 30
    }
];

const outerRadius = 60;
const nPoints = 70;


// --------------------------------------------------
// 2. Create SVG
// --------------------------------------------------

const svg = d3.select("#precision_bias_plot")
    .append("svg")
    .attr("viewBox", `0 0 ${width} ${height}`)
    .attr("width", "100%")
    .attr("preserveAspectRatio", "xMidYMid meet");


// --------------------------------------------------
// 3. Draw the four targets
// --------------------------------------------------

centres.forEach(panel => {

    const {x, y, title} = panel;

    // Panel title
    svg.append("text")
        .attr("x", x)
        .attr("y", y - 75)
        .attr("text-anchor", "middle")
        .style("font-size", "20px")
        .text(title);

    // Target rings
    [outerRadius, outerRadius * 0.67, outerRadius * 0.34].forEach(r => {

        svg.append("circle")
            .attr("cx", x)
            .attr("cy", y)
            .attr("r", r)
            .attr("fill", "white")
            .attr("stroke", "#138086")
            .attr("stroke-width", 5);

    });
    
    // Centre of target
    svg.append("circle")
        .attr("cx", x)
        .attr("cy", y)
        .attr("r", 11)
        .attr("fill", "#138086");

    // --------------------------------------------------
    // 4. Generate observations
    // --------------------------------------------------

    const randomX = d3.randomNormal(
        x + panel.biasX,
        panel.precision
    );

    const randomY = d3.randomNormal(
        y + panel.biasY,
        panel.precision
    );

    const points = d3.range(nPoints).map(i => ({
        x: randomX(),
        y: randomY()
    }));

    // Draw observations
    svg.selectAll(null)
        .data(points)
        .enter()
        .append("circle")
        .attr("cx", d => d.x)
        .attr("cy", d => d.y)
        .attr("r", 2)
        .attr("fill", "#111");

    

});

})();
