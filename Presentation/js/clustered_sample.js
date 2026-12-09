(function() {

// Set dimensions
var width = 1000
var height = 500

var panel_width = width/2
var panel_height = height*0.7

var padding = 60


// Create data
var data = [];

d3.range(1, 21).forEach(x => {
    d3.range(1, 21).forEach(y => {

        // Each cluster contains 4 columns and 10 rows
        const cluster_x = Math.floor((x - 1) / 4);
        const cluster_y = Math.floor((y - 1) / 10);

        const cluster = cluster_y * 5 + cluster_x;

        data.push({
            x: x,
            y: y,
            cluster: cluster
        });
    });
});

// Create svg
var svg = d3.select("#clustered_plot")
    .append("svg")
    .attr("width", width)
    .attr("height", height)
    .attr("transform", "translate(0,20)");

// Add population panel title
svg.append("text")
    .attr("x", panel_width / 2)
    .attr("y", 25)
    .attr("text-anchor", "middle")
    .style("font-size", "24px")
    .text("Sampling Frame");


// Define scales
var xscale = d3.scaleLinear()
               .domain([d3.min(data, d => d.x), d3.max(data, d => d.x)])
               .range([padding, panel_width-padding])

var yscale = d3.scaleLinear()
               .domain([d3.min(data, d => d.y), d3.max(data, d => d.y)])
               .range([panel_height-padding, padding])


// Draw points representing population
var population = svg.selectAll("circle.population")
  .data(data)
  .enter().append("circle")
  .attr("class", "population")
  .attr("cx", d => xscale(d.x))
  .attr("cy", d => yscale(d.y))
  .attr("r", 6)
  .attr("fill", "#138086");


// Create cluster rectangles
const clusters = d3.range(0, 10).map(cluster => {

    const cluster_x = cluster % 5;
    const cluster_y = Math.floor(cluster / 5);

    const x_start = cluster_x * 4 + 1;
    const y_start = cluster_y * 10 + 1;

    return {
        id: cluster,
        x: xscale(x_start) - (xscale(2) - xscale(1)) / 2,
        y: yscale(y_start + 9) - (yscale(1) - yscale(2)) / 2,
        width: (xscale(4) - xscale(1)) + (xscale(2) - xscale(1)),
        height: (yscale(1) - yscale(2)) * 10
    };

});

let selected_clusters = [];

// Button interaction
d3.select("#clustered_sample_first_stage_button")
    .on("click", function() {
      
        
    // Draw semi-transparent rectangles
    const cluster_rectangles = svg.selectAll("rect.cluster")
        .data(clusters)
        .enter()
        .append("rect")
        .attr("class", "cluster")
        .attr("x", d => d.x)
        .attr("y", d => d.y)
        .attr("width", d => d.width)
        .attr("height", d => d.height)
        .attr("fill", "#397ba0")
        .attr("fill-opacity", 0.15)
        .attr("stroke", "#397ba0")
        .attr("stroke-width", 1.5);
        
    // Randomly select 4 clusters
    selected_clusters = d3.shuffle([...clusters])
        .slice(0, 4)
        .map(d => d.id);

    // Highlight selected clusters
    cluster_rectangles
        .transition()
        .duration(500)
        .attr("fill", d =>
            selected_clusters.includes(d.id) ? "#DC8665" : "#397ba0"
        )
        .attr("fill-opacity", d =>
            selected_clusters.includes(d.id) ? 0.5 : 0.15
        )
        .attr("stroke", d =>
            selected_clusters.includes(d.id) ? "#DC8665" : "#397ba0"
        );


});

// Second-stage sampling
d3.select("#clustered_sample_second_stage_button")
    .on("click", function() {

        // Reset sample indicator
        data.forEach(d => d.in_sample = false);

        // Randomly select 10 individuals within each selected cluster
        selected_clusters.forEach(cluster_id => {

            const cluster_sample = d3.shuffle(
                data.filter(d => d.cluster === cluster_id)
            ).slice(0, 10);

            cluster_sample.forEach(d => d.in_sample = true);

        });

        // Create separate data object with just the sampled individuals
        var sample_data = data
            .filter(d => d.in_sample)
            .map(d => ({...d}));

        // Add a title to the right-hand panel
        svg.selectAll("text.sample_title")
            .data([null])
            .join("text")
            .attr("class", "sample_title")
            .attr("x", panel_width + panel_width / 2)
            .attr("y", 25)
            .attr("text-anchor", "middle")
            .style("font-size", "24px")
            .text("Sample");

        // Draw duplicate sample points
        var sample = svg.selectAll("circle.sample")
            .data(sample_data)
            .enter()
            .append("circle")
            .attr("class", "sample")
            .attr("cx", d => xscale(d.x))
            .attr("cy", d => yscale(d.y))
            .attr("r", 6)
            .attr("fill", "#138086")
            .transition()
            .duration(500)
            .attr("stroke", "blue")
            .attr("stroke-width", 3)
            .transition()
            .duration(500)
            .attr("transform", "translate(" + width/2 + ",0)")
            .transition()
            .duration(500)
            .attr("stroke-width", 0);

    });

})();