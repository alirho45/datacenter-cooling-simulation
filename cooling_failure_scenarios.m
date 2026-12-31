% Data center cooling failure: scenario comparison
%
% Solves the same heat balance as DataCenterCoolingFailure.slx in plain
% MATLAB code, so the two can be checked against each other.
%
%   C * dT/dt = Qservers - Qmain - Qbackup + K * (Tambient - T)
%
% Run this file to print the results table and save scenario_chart_matlab.png.

clear; close all;

% ---- Room (assumed values for a small 10-rack server room) ----
p.Qservers = 75000;    % heat from the servers, W (10 racks x 7.5 kW)
p.C        = 5e6;      % effective thermal capacitance, J/K
p.K        = 500;      % heat exchange with surroundings, W/K
p.Tambient = 20;       % temperature outside the room, C
p.Tstart   = 24;       % normal room temperature, C
p.Tlimit   = 27;       % overheating limit, C

% ---- Backup cooling control ----
p.Ton      = 26.3;     % backup is told to start at this temperature, C
p.Toff     = 24;       % backup is told to stop at this temperature, C

% ---- Simulation (time 0 = the moment the main cooling fails) ----
p.dt       = 0.1;      % time step, s
p.tEnd     = 900;      % length of run, s

% ---- Scenarios:  name, backup capacity (W), startup delay (s) ----
scenarios = {
    'Backup starts in 30 s',     75000, 30
    'Backup starts late (60 s)', 75000, 60
    'Backup fails',                  0, 30
};

colors = [0.00 0.45 0.70; 0.90 0.60 0.00; 0.45 0.25 0.60];
fig = figure('Color', 'w', 'Position', [100 100 1000 560]);
hold on;

fprintf('\n%-28s %10s %14s %16s\n', 'Scenario', 'Peak (C)', ...
        'Reaches 27 C', 'Time above 27 C');

for s = 1:size(scenarios, 1)
    [t, T] = simulateRoom(p, scenarios{s,2}, scenarios{s,3});

    over = T >= p.Tlimit;                  % logical indexing
    if any(over)
        firstOver = sprintf('%.1f s', t(find(over, 1)));
    else
        firstOver = 'never';
    end
    if over(end)
        note = 'still rising';             % peak is only the end of the run
    else
        note = sprintf('%.0f s', sum(over) * p.dt);
    end
    fprintf('%-28s %10.2f %14s %16s\n', scenarios{s,1}, max(T), firstOver, note);

    plot(t/60, T, 'LineWidth', 2.5, 'Color', colors(s,:), ...
         'DisplayName', scenarios{s,1});
end

plot([0 p.tEnd/60], [p.Tlimit p.Tlimit], 'r--', 'LineWidth', 1.5, ...
     'DisplayName', '27 C limit');
xlabel('Minutes since main cooling failed');
ylabel('Room temperature (C)');
title('Without backup, the room reaches 27 C in about 3.5 minutes');
legend('Location', 'northwest');
grid on;
xlim([0 10]); ylim([23.5 31]);
print(fig, 'scenario_chart_matlab.png', '-dpng', '-r200');

% ---- How slow can the backup be? (exact solution, no time steps) ----
Tfinal   = p.Tambient + p.Qservers / p.K;  % where the room would level off
tau      = p.C / p.K;                      % time constant, s
timeTo   = @(T) tau * log((Tfinal - p.Tstart) ./ (Tfinal - T));
fprintf('\nHand check, time to %g C with no backup: %.2f s\n', p.Tlimit, timeTo(p.Tlimit));
fprintf('Longest backup startup that stays under %g C: %.1f s\n\n', ...
        p.Tlimit, timeTo(p.Tlimit) - timeTo(p.Ton));


function [t, T] = simulateRoom(p, Qbackup, delay)
% Steps the heat balance forward in time after the main cooling fails.
    t = 0:p.dt:p.tEnd;
    T = zeros(size(t));
    T(1) = p.Tstart;
    command = false(size(t));              % what the relay asks for
    lag = round(delay / p.dt);             % startup delay in time steps

    for k = 1:numel(t)-1
        % Relay: on at Ton, off at Toff, otherwise keep the last state
        if T(k) >= p.Ton
            command(k) = true;
        elseif T(k) <= p.Toff
            command(k) = false;
        elseif k > 1
            command(k) = command(k-1);
        end

        % The backup follows the command after the startup delay
        running = k > lag && command(k - lag);

        heatIn = p.Qservers - running * Qbackup + p.K * (p.Tambient - T(k));
        T(k+1) = T(k) + heatIn / p.C * p.dt;
    end
end
