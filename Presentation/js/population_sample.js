(function() {

// Set dimensions
var width = 1000
var height = 400

var panel_width = width/2
var panel_height = height*0.7

var padding = 60

// Create data
var data = [];

d3.range(1, 11).forEach(x => {
    d3.range(1, 11).forEach(y => {
        data.push({
            x: x,
            y: y,
            in_sample: Math.random() < 0.1
        });
    });
});

// Create svg
var svg = d3.select("#population_sample_plot")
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
    .text("Population");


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
  

// Button interaction
d3.select("#population_sample_button")
    .on("click", function() {
      
        // Create separate data object with just the sampled points
        var sample_data = data
                            .filter(d => d.in_sample)
                            .map(d => ({...d}));
        
        // Draw the sample points
        var sample = svg.selectAll("circle.sample")
                          .data(sample_data)
                          .enter().append("circle")
                          .attr("class", "sample")
                          .attr("cx", d => xscale(d.x))
                          .attr("cy", d => yscale(d.y))
                          .attr("r", 6)
                          .attr("fill", "#138086")
                          .transition().duration(500)
                          .attr("stroke", "blue")
                          .attr("stroke-width", 3)
                          .transition().duration(500)
                          .attr("transform", "translate(" + width/2 + ",0)")
                          .transition().duration(500)
                          .attr("stroke-width", 0);
      
      // Add the title for the sample panel
      svg.append("text")
        .attr("x", panel_width + panel_width / 2)
        .attr("y", 25)
        .attr("text-anchor", "middle")
        .style("font-size", "24px")
        .text("Sample")
        .attr("opacity", 0)
        .transition().delay(1000).duration(500)
        .attr("opacity", 1);
      


});
  
})();