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
        data.push({
            x: x,
            y: y,
        });
    });
});

// Create group assignments
var groups = [
    ...Array(280).fill("A"),
    ...Array(120).fill("B")
];

// Randomly shuffle group assignments
d3.shuffle(groups);

// Assign groups to observations
data.forEach((d, i) => {
    d.group = groups[i];
});

// Create sample indicator
d3.group(data, d => d.group).forEach(groupData => {

    // Randomly shuffle observations within group
    d3.shuffle(groupData);

    // Select 10% of observations
    const n_sample = Math.round(groupData.length * 0.1);

    groupData.forEach((d, i) => {
        d.in_sample = i < n_sample;
    });

});

// Create svg
var svg = d3.select("#stratified_plot")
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
    .text("Sampling frame");


// Define scales
var xscale = d3.scaleLinear()
               .domain([d3.min(data, d => d.x), d3.max(data, d => d.x)])
               .range([padding, panel_width-padding])

var yscale = d3.scaleLinear()
               .domain([d3.min(data, d => d.y), d3.max(data, d => d.y)])
               .range([panel_height-padding, padding])

// Define colour scale
var colourscale = d3.scaleOrdinal()
                      .domain(["A", "B"])
                      .range(["#138086", "#DC8665"])
                      
// Draw points representing population
var population = svg.selectAll("circle.population")
  .data(data)
  .enter().append("circle")
  .attr("class", "population")
  .attr("cx", d => xscale(d.x))
  .attr("cy", d => yscale(d.y))
  .attr("r", 6)
  .attr("fill", d => colourscale(d.group));
  
// Calculate population proportions
var population_props = d3.rollups(
                              data,
                              v => v.length / data.length,
                              d => d.group
                          ).map(([group, proportion]) => ({
                              group: group,
                              proportion: proportion
                          }));


// Bar chart dimensions
var bar_height = 100;
var bar_width = panel_width - 2 * padding;

// Define scales
var bar_xscale = d3.scaleLinear()
    .domain([0, 1])
    .range([0, bar_width]);

var bar_yscale = d3.scaleBand()
    .domain(["A", "B"])
    .range([0, bar_height])
    .padding(0.3);

// Create bar chart group
var population_barchart = svg.append("g")
    .attr("transform", `translate(${padding}, ${panel_height})`);

// Draw bars
population_barchart.selectAll("rect")
    .data(population_props)
    .enter()
    .append("rect")
    .attr("x", 0)
    .attr("y", d => bar_yscale(d.group))
    .attr("width", d => bar_xscale(d.proportion))
    .attr("height", bar_yscale.bandwidth())
    .attr("fill", d => colourscale(d.group));

// Add group labels
population_barchart.selectAll("text.group")
    .data(population_props)
    .enter()
    .append("text")
    .attr("class", "group")
    .attr("x", -10)
    .attr("y", d => bar_yscale(d.group) + bar_yscale.bandwidth() / 2)
    .attr("text-anchor", "end")
    .attr("dominant-baseline", "middle")
    .style("font-size", "20px")
    .text(d => d.group);

// Add proportion labels
population_barchart.selectAll("text.proportion")
    .data(population_props)
    .enter()
    .append("text")
    .attr("class", "proportion")
    .attr("x", d => bar_xscale(d.proportion) + 5)
    .attr("y", d => bar_yscale(d.group) + bar_yscale.bandwidth() / 2)
    .attr("dominant-baseline", "middle")
    .style("font-size", "20px")
    .text(d => d3.format(".1%")(d.proportion));


// Button interaction
d3.select("#stratified_sample_button")
    .on("click", function() {
      
      const columns = 20;
      
      ["A", "B"].forEach((group, groupIndex) => {
      
        const groupData = data.filter(d => d.group === group);
      
        groupData.forEach((d, i) => {
      
          d.newX = i % columns;
      
          // Offset the second group below the first
          d.newY = Math.floor(i / columns) + (groupIndex * 14);
      
        });
      
      });
      
      population
        .transition()
        .duration(1500)
        .attr("cx", d => xscale(d.newX))
        .attr("cy", d => yscale(d.newY));
        
              
    const sample_data_a = data
    .filter(d => d.in_sample && d.group == "A")
    .map(d => ({...d}));
    
    
    // Draw the sample points
    var sample_a = svg.selectAll("circle.sample_a")
                      .data(sample_data_a)
                      .enter().append("circle")
                      .attr("class", "sample_a")
                      .attr("cx", d => xscale(d.newX))
                      .attr("cy", d => yscale(d.newY))
                      .attr("r", 6)
                      .attr("fill", d => colourscale(d.group))
                      .attr("opacity", 0)
                      .transition().delay(1500).duration(500)
                      .attr("opacity", 1)
                      .attr("stroke", "blue")
                      .attr("stroke-width", 3)
                      .transition().duration(500)
                      .attr("transform", "translate(" + width/2 + ",0)")
                      .transition().duration(500)
                      .attr("stroke-width", 0);
                      
      
    const sample_data_b = data
    .filter(d => d.in_sample && d.group == "B")
    .map(d => ({...d}));
    
    
    // Draw the sample points
    var sample_b = svg.selectAll("circle.sample_b")
                      .data(sample_data_b)
                      .enter().append("circle")
                      .attr("class", "sample_b")
                      .attr("cx", d => xscale(d.newX))
                      .attr("cy", d => yscale(d.newY))
                      .attr("r", 6)
                      .attr("fill", d => colourscale(d.group))
                      .transition().delay(3000).duration(500)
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
        .transition().delay(4500).duration(500)
        .attr("opacity", 1);
      
      
      // Create a data object with all the sampled data
      const sample_data = data
            .filter(d => d.in_sample)
            .map(d => ({...d}));
      
      // Calculate sample proportions
      var sample_props = d3.rollups(
                                    sample_data,
                                    v => v.length / sample_data.length,
                                    d => d.group
                                ).map(([group, proportion]) => ({
                                    group: group,
                                    proportion: proportion
                                }));
                                
                                
          
      // Create bar chart group
      var sample_barchart = svg.append("g")
          .attr("transform", `translate(${panel_width+padding}, ${panel_height})`);
      
      // Draw bars
      sample_barchart.selectAll("rect")
          .data(sample_props)
          .enter()
          .append("rect")
          .attr("x", 0)
          .attr("y", d => bar_yscale(d.group))
          .attr("width", 0)
          .attr("height", bar_yscale.bandwidth())
          .attr("fill", d => colourscale(d.group))
          .transition().delay(5000).duration(500)
          .attr("width", d => bar_xscale(d.proportion));
      
      // Add group labels
      sample_barchart.selectAll("text.group")
          .data(sample_props)
          .enter()
          .append("text")
          .attr("class", "group")
          .attr("x", -10)
          .attr("y", d => bar_yscale(d.group) + bar_yscale.bandwidth() / 2)
          .attr("text-anchor", "end")
          .attr("dominant-baseline", "middle")
          .style("font-size", "20px")
          .text(d => d.group)
          .attr("opacity", 0)
          .transition().delay(5000).duration(500)
          .attr("opacity", 1);
      
      // Add proportion labels
      sample_barchart.selectAll("text.proportion")
          .data(sample_props)
          .enter()
          .append("text")
          .attr("class", "proportion")
          .attr("x", d => bar_xscale(d.proportion) + 5)
          .attr("y", d => bar_yscale(d.group) + bar_yscale.bandwidth() / 2)
          .attr("dominant-baseline", "middle")
          .style("font-size", "20px")
          .text(d => d3.format(".1%")(d.proportion))
          .attr("opacity", 0)
          .transition().delay(5000).duration(500)
          .attr("opacity", 1);
      
      

});
 

})();