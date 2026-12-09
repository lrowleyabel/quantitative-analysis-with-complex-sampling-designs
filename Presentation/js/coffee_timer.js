
(() => {

  // --------------------------------------------------
  // 1. INITIAL SETUP
  // --------------------------------------------------

  const svg = d3.select("#coffee_svg");

  const durationInput = document.getElementById("coffee_duration");
  const startButton = document.getElementById("coffee_start_button");
  const countdown = document.getElementById("coffee_countdown");
  
  const width = 500;
  const height = 360;

  // Colours
  const cupColour = "#E3F0ED";
  const cupOutline = "#138086";
  const coffeeColour = "#285F60";
  const backgroundColour = "#F0F7F6";

  // Timer state
  let duration = 10 * 60;
  let remaining = duration;
  let endTime = null;
  let running = false;

  let interval = null;
  let dropTimer = null;
  let dropCount = 0;

  // --------------------------------------------------
  // 2. DRAW THE COFFEE CUP
  // --------------------------------------------------

  const defs = svg.append("defs");

  // Clip coffee to the inside of the cup
  defs.append("clipPath")
    .attr("id", "coffee_clip")
    .append("path")
    .attr("d", "M135,105 L365,105 L335,285 Q250,310 165,285 Z");

  // Cup handle
  svg.append("path")
    .attr("d", "M355,145 C455,110 455,250 345,245")
    .attr("fill", "none")
    .attr("stroke", cupOutline)
    .attr("stroke-width", 20)
    .attr("stroke-linecap", "round");

  svg.append("path")
    .attr("d", "M355,145 C430,125 430,225 350,230")
    .attr("fill", "none")
    .attr("stroke", cupColour)
    .attr("stroke-width", 11)
    .attr("stroke-linecap", "round");

  // Cup body
  svg.append("path")
    .attr("d", "M135,105 L365,105 L335,285 Q250,310 165,285 Z")
    .attr("fill", cupColour)
    .attr("stroke", cupOutline)
    .attr("stroke-width", 6)
    .attr("stroke-linejoin", "round");

  // Group containing coffee
  const coffee = svg.append("g")
    .attr("clip-path", "url(#coffee_clip)");

  // Coffee liquid
  const coffeeLiquid = coffee.append("rect")
    .attr("x", 125)
    .attr("y", 290)
    .attr("width", 250)
    .attr("height", 0)
    .attr("fill", coffeeColour);

  // Coffee surface
  const coffeeSurface = coffee.append("ellipse")
    .attr("cx", 250)
    .attr("cy", 290)
    .attr("rx", 115)
    .attr("ry", 10)
    .attr("fill", "#66AAA5")
    .attr("opacity", 0);

  // Cup rim
  svg.append("ellipse")
    .attr("cx", 250)
    .attr("cy", 105)
    .attr("rx", 115)
    .attr("ry", 12)
    .attr("fill", cupColour)
    .attr("stroke", cupOutline)
    .attr("stroke-width", 5);

  // --------------------------------------------------
  // 3. DRAW THE COFFEE DROPLET
  // --------------------------------------------------

  const drop = svg.append("path")
    .attr("class", "coffee-drop")
    .attr("d", "M0,-10 C-6,-2 -7,3 0,9 C7,3 6,-2 0,-10 Z")
    .attr("fill", coffeeColour)
    .attr("opacity", 0);

  // Ripple
  const ripple = coffee.append("ellipse")
    .attr("cx", 250)
    .attr("cy", 290)
    .attr("rx", 0)
    .attr("ry", 0)
    .attr("fill", "none")
    .attr("stroke", "#B58A68")
    .attr("stroke-width", 2)
    .attr("opacity", 0);

  // --------------------------------------------------
  // 4. COFFEE LEVEL
  // --------------------------------------------------

  function getCoffeeLevel() {

    const progress = 1 - remaining / duration;

    return 290 - 180 * progress;

  }

  function updateCoffee() {

    const progress = 1 - remaining / duration;

    const bottom = 290;
    const top = 110;

    const level = bottom - (bottom - top) * progress;

    coffeeLiquid
      .attr("y", level)
      .attr("height", bottom - level + 25);

    coffeeSurface
      .attr("cy", level)
      .attr("opacity", progress > 0 ? 1 : 0);

    ripple
      .attr("cy", level);

  }

  // --------------------------------------------------
  // 5. SEQUENTIAL COFFEE DROPS
  // --------------------------------------------------

  function scheduleDrop(delay = 300) {

    if (!running) return;

    dropTimer = d3.timeout(() => {

      dropTimer = null;

      if (!running) return;

      // Alternate impact positions
      const positions = [205, 250, 295];

      const x = positions[dropCount % positions.length];

      dropCount++;

      const level = getCoffeeLevel();

      // Position drop above the cup
      drop
        .interrupt()
        .attr("transform", `translate(${x}, 25)`)
        .attr("opacity", 1);

      // Animate falling drop
      drop
        .transition()
        .duration(700)
        .ease(d3.easeCubicIn)
        .attr("transform", `translate(${x}, ${level - 8})`)
        .on("end", () => {

          if (!running) return;

          // Drop disappears into coffee
          drop.attr("opacity", 0);

          // Create expanding ripple
          ripple
            .interrupt()
            .attr("cx", x)
            .attr("cy", level)
            .attr("rx", 2)
            .attr("ry", 2)
            .attr("opacity", 0.9)
            .transition()
            .duration(550)
            .ease(d3.easeQuadOut)
            .attr("rx", 27)
            .attr("ry", 7)
            .attr("opacity", 0);

          // Animate coffee surface
          coffeeSurface
            .interrupt()
            .transition()
            .duration(150)
            .attr("ry", 17)
            .transition()
            .duration(450)
            .ease(d3.easeElasticOut.amplitude(1).period(0.4))
            .attr("ry", 10);

          // Schedule next drop
          scheduleDrop(650);

        });

    }, delay);

  }

  function animateDrops() {

    if (dropTimer) return;

    scheduleDrop(200);

  }

  function stopDrops() {

    // Cancel next scheduled drop
    if (dropTimer) {
      dropTimer.stop();
      dropTimer = null;
    }

    // Stop falling drop
    drop.interrupt()
      .attr("opacity", 0);

    // Stop ripple
    ripple.interrupt()
      .attr("opacity", 0);

    // Restore coffee surface
    coffeeSurface.interrupt()
      .attr("ry", 10);

  }

  // --------------------------------------------------
  // 6. COUNTDOWN DISPLAY
  // --------------------------------------------------

  function updateCountdown() {

    const minutes = Math.floor(remaining / 60);
    const seconds = remaining % 60;

    countdown.textContent =
      `${String(minutes).padStart(2, "0")}:${String(seconds).padStart(2, "0")}`;

  }

  // --------------------------------------------------
  // 7. TIMER
  // --------------------------------------------------

  function tick() {

    remaining = Math.max(
      0,
      Math.ceil((endTime - Date.now()) / 1000)
    );

    updateCountdown();
    updateCoffee();

    if (remaining <= 0) {
      finishTimer();
    }

  }

  function startTimer() {

    if (remaining <= 0) {
      resetTimer();
    }

    running = true;

    endTime = Date.now() + remaining * 1000;

    startButton.textContent = "Pause";

    animateDrops();

    if (interval) interval.stop();

    interval = d3.interval(tick, 100);

  }

  function pauseTimer() {

    // Save remaining time
    remaining = Math.max(
      0,
      Math.ceil((endTime - Date.now()) / 1000)
    );

    running = false;

    if (interval) {
      interval.stop();
      interval = null;
    }

    stopDrops();

    updateCountdown();
    updateCoffee();

    startButton.textContent = "Resume";

  }

  function finishTimer() {

    running = false;

    if (interval) {
      interval.stop();
      interval = null;
    }

    stopDrops();

    remaining = 0;

    updateCountdown();
    updateCoffee();

    startButton.textContent = "Start again";
  }

  // --------------------------------------------------
  // 8. RESET TIMER
  // --------------------------------------------------

  function resetTimer() {

    if (interval) {
      interval.stop();
      interval = null;
    }

    running = false;

    stopDrops();

    remaining = duration;
    endTime = null;
    dropCount = 0;

    updateCountdown();
    updateCoffee();

    startButton.textContent = "Start coffee break";

  }

  // --------------------------------------------------
  // 9. BUTTON AND INPUT EVENTS
  // --------------------------------------------------

  startButton.addEventListener("click", () => {

    if (running) {
      pauseTimer();
    } else {
      startTimer();
    }

  });

  durationInput.addEventListener("change", () => {

    if (running) return;

    let minutes = Number(durationInput.value);

    minutes = Math.max(1, Math.min(120, minutes || 1));

    durationInput.value = minutes;

    duration = minutes * 60;

    resetTimer();

  });

  // --------------------------------------------------
  // 10. INITIALISE
  // --------------------------------------------------

  updateCountdown();
  updateCoffee();

})();
