# Data Center Cooling Failure Simulator

**If the main cooling in a server room fails, how quickly does the backup have to start to keep the room under 27 °C?**

![Room temperature after a cooling failure](scenario_chart.png)

- With no backup, the room goes from 24 °C to 27 °C in **3 minutes 28 seconds**.
- With the backup triggered at 26.3 °C and running 30 seconds later, it peaks at **26.73 °C** and stays under the limit.
- At that trigger point, the backup has at most **48 seconds** to start.

Built in Simulink and checked against an independent MATLAB calculation. The room is a 10-rack, 75 kW example with assumed values, not a real site.

## Files

| File | What it is |
|---|---|
| `DataCenterCoolingFailure.slx` | The Simulink model: heat balance, backup cooling and two alarm levels |
| `cooling_failure_scenarios.m` | Runs the three scenarios in plain MATLAB, prints the results and saves a chart |
| `scenario_chart.png` | The chart above |
| [`Datacenter Cooling Simulation - Documentation.pdf`](<Datacenter Cooling Simulation - Documentation.pdf>) | Full write-up: assumptions, results, problems solved and limitations |

## Run it

Built with MATLAB R2026b. Open the model in Simulink and press Run, or run this in MATLAB from the project folder:

```matlab
cooling_failure_scenarios
```

## What I learned

Simulink's default step size (160 seconds for this run) skipped over a 30-second startup delay and hid about three quarters of the temperature spike. Limiting the step to 1 second fixed it.

## Next

Changing server load over the day, and a backup that runs until the main cooling returns.
