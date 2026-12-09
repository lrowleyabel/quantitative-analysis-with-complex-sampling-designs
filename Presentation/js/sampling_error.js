(function() {

// --------------------------------------------------
// 1. Set dimensions and panel positions
// --------------------------------------------------

const width = 1100;
const height = 400;

const panel_width = 330;

const population_left = 0;
const sample_left = 365;
const histogram_left = 730;


// --------------------------------------------------
// 2. Create population data
// --------------------------------------------------

const data = [];

const groups = [
    ...Array(40).fill("A"),
    ...Array(60).fill("B")
];

d3.shuffle(groups);

d3.range(0, 100).forEach(i => {
    data.push({
        id: i,
        x: i % 10,
        y: Math.floor(i / 10),
        group: groups[i]
    });
});

// True population proportion
const population_prop = data.filter(d => d.group === "A").length / data.length;


// --------------------------------------------------
// 3. Define scales and colours
// --------------------------------------------------

const xscale = d3.scaleLinear()
    .domain([0, 9])
    .range([population_left + 35, population_left + 295]);

const yscale = d3.scaleLinear()
    .domain([0, 9])
    .range([310, 90]);

const colourscale = d3.scaleOrdinal()
    .domain(["A", "B"])
    .range(["#138086", "#DC8665"]);


// --------------------------------------------------
// 4. Create SVG
// --------------------------------------------------

const svg = d3.select("#sampling_error_plot")
    .append("svg")
    .attr("width", width)
    .attr("height", height);


// Panel titles
[
    {name: "Population", x: population_left + panel_width / 2},
    {name: "Sample", x: sample_left + panel_width / 2},
    {name: "Sampling distribution", x: histogram_left + panel_width / 2}
].forEach(d => {

    svg.append("text")
        .attr("x", d.x)
        .attr("y", 35)
        .attr("text-anchor", "middle")
        .style("font-size", "22px")
        .style("font-weight", "bold")
        .text(d.name);

});


// --------------------------------------------------
// 5. Draw population
// --------------------------------------------------

const population = svg.selectAll("circle.population")
    .data(data)
    .enter()
    .append("circle")
    .attr("class", "population")
    .attr("cx", d => xscale(d.x))
    .attr("cy", d => yscale(d.y))
    .attr("r", 6)
    .attr("fill", d => colourscale(d.group));


// Population proportion
svg.append("text")
    .attr("x", population_left + panel_width / 2)
    .attr("y", 365)
    .attr("text-anchor", "middle")
    .style("font-size", "16px")
    .attr("fill", "#138086")
    .text("Population proportion that owns car: " + d3.format(".0%")(population_prop));


// --------------------------------------------------
// 6. Set up histogram
// --------------------------------------------------

const histogram_xscale = d3.scaleLinear()
    .domain([0, 1])
    .range([histogram_left + 35, histogram_left + 295]);

const histogram_baseline = 310;

const histogram_yscale = d3.scaleLinear()
  .domain([0, 20]) 
  .range([histogram_baseline, 150]);

// X axis
svg.append("g")
    .attr("transform", `translate(0, ${histogram_baseline})`)
    .call(
        d3.axisBottom(histogram_xscale)
            .ticks(5)
            .tickFormat(d3.format(".0%"))
    )
    .selectAll("text")
    .style("font-size", "12px");

// X axis label
svg.append("text")
    .attr("x", histogram_left + panel_width / 2)
    .attr("y", 365)
    .attr("text-anchor", "middle")
    .style("font-size", "16px")
    .text("Sample proportion that owns car");

// True population proportion
svg.append("line")
    .attr("x1", histogram_xscale(population_prop))
    .attr("x2", histogram_xscale(population_prop))
    .attr("y1", 80)
    .attr("y2", histogram_baseline)
    .attr("stroke", "#397ba0")
    .attr("stroke-width", 2)
    .attr("stroke-dasharray", "6,4");

svg.append("text")
    .attr("x", histogram_xscale(population_prop))
    .attr("y", 65)
    .attr("text-anchor", "middle")
    .style("font-size", "14px")
    .text("True proportion");

// Sample count
svg.append("text")
    .attr("id", "counter")
    .attr("x", sample_left + panel_width / 2)
    .attr("y", 365)
    .attr("text-anchor", "middle")
    .attr("opacity", 0)
    .style("font-size", "16px")
    .text("Sample number 1");
    
// Keep track of the number of samples at each proportion
const sampleCounts = new Map();

function takeSample(speed, onComplete) {

    // Randomly select 20 observations
    const sample_data = d3.shuffle([...data]).slice(0, 20);

    // Calculate sample proportion
    const sample_prop = sample_data.filter(d => d.group === "A").length / 20;

    // Remove previous sample from middle panel
    svg.selectAll(".sample, .sample-summary").remove();

    // Draw sample points
    const sample = svg.selectAll("circle.sample")
        .data(sample_data)
        .enter()
        .append("circle")
        .attr("class", "sample")
        .attr("cx", d => xscale(d.x))
        .attr("cy", d => yscale(d.y))
        .attr("r", 6)
        .attr("fill", d => colourscale(d.group))
        .attr("stroke", "blue")
        .attr("stroke-width", "2px");

    // Move sample points into middle panel
    sample.transition()
        .duration(500*speed)
        .attr("transform", "translate(" + sample_left + ",0)")
        .attr("stroke-width", "0px");

    // Arrange points in a circle
    sample.transition()
        .delay(500*speed)
        .duration(500*speed)
        .attr("cx", (d, i) => {
            const angle = (i / 20) * 2 * Math.PI;
            return panel_width / 2 + 75 * Math.cos(angle);
        })
        .attr("cy", (d, i) => {
            const angle = (i / 20) * 2 * Math.PI;
            return 250 + 75 * Math.sin(angle);
        });

    // Display sample proportion
    const summary = svg.append("g")
        .attr("class", "sample-summary")
        .attr("transform", `translate(${sample_left + panel_width / 2},250)`)
        .attr("opacity", 0);

    summary.append("circle")
        .attr("r", 32)
        .attr("fill", "#397ba0");

    summary.append("text")
        .attr("text-anchor", "middle")
        .attr("dominant-baseline", "middle")
        .attr("fill", "white")
        .style("font-size", "17px")
        .text(d3.format(".0%")(sample_prop));

    summary.transition()
        .delay((500*speed) + (500*speed))
        .duration(500*speed)
        .attr("opacity", 1);

    // Move sample statistic into histogram
    summary.transition()
        .delay((500*speed) + (500*speed) + (500*speed))
        .duration(500*speed)
        .attr("transform",
            `translate(${histogram_xscale(sample_prop)}, ${histogram_baseline - 18})`
        )
        .on("end", function() {

            const key = sample_prop.toFixed(2);
            const count = sampleCounts.get(key) || 0;
            
            sampleCounts.set(key, count + 1);
            
            const dot_y = histogram_yscale(count + 0.5);
            
            svg.append("circle")
              .attr("cx", histogram_xscale(sample_prop))
              .attr("cy", dot_y)
              .attr("r", 4)
              .attr("fill", "#138086");
              
            summary.remove();

            // Call the completion callback
            if (onComplete) onComplete();

        });

    // Shrink summary circle
    summary.select("circle")
        .transition()
        .delay((500*speed) + (500*speed) + (500*speed) + (500*speed))
        .duration(1000*speed)
        .attr("r", 7)
        .attr("fill", "#138086");

    summary.select("text")
        .transition()
        .delay((500*speed) + (500*speed) + (500*speed) + (500*speed))
        .duration(1000*speed)
        .attr("opacity", 0);

}

// --------------------------------------------------
// 7. Button interaction
// --------------------------------------------------
// Individual sample button
d3.select("#sampling_error_button")
    .on("click", function() {

        const button = d3.select(this);

        button.property("disabled", true);

        takeSample(2, () => {
            button.property("disabled", false);
        });

    });


// Run 100 samples button
d3.select("#run_100_button")
    .on("click", function() {

        const button = d3.select(this);

        button.property("disabled", true);

        let remaining = 100;
        

        function runNext() {

            if (remaining === 0) {
                button.property("disabled", false);
                return;
            }

            remaining--;
            
            const sampleNumber = 100 - remaining;
            
            svg.selectAll("#counter")
                .text("Sample number " + sampleNumber)
                .transition()
                .duration(100)
                .attr("opacity", 1);
            
            // Progress through the 100 simulations (0 to 1)
            const progress = (100 - remaining) / 99;
            
            let duration;

            if (remaining === 99) {
                duration = 500;
            } else if (remaining === 98) {
                duration = 250;
            } else if (remaining === 97) {
                duration = 100;
            } else if (remaining <= 1) {
                duration = 250;
            } else if (remaining === 2) {
                duration = 250;
            } else if (remaining === 3) {
                duration = 100;
            } else {
                duration = 10;
            }
            
            const speed = duration / 500;

            console.log("Remaining: " + remaining);
            console.log("Progress: " + progress);
            console.log("Speed: ", + speed);

            takeSample(speed, () => {

                // Wait before starting the next sample
                setTimeout(runNext, 10);

            });

        }

        runNext();

    });
})();