const os = require('os');

function cpuAverage() {
    const cpus = os.cpus();

    let idle = 0;
    let total = 0;

    cpus.forEach(cpu => {
        for (const type in cpu.times) {
            total += cpu.times[type];
        }

        idle += cpu.times.idle;
    });

    return {
        idle: idle / cpus.length,
        total: total / cpus.length
    };
}

exports('GetSystemStats', async () => {
    const start = cpuAverage();

    await new Promise(resolve => setTimeout(resolve, 100));

    const end = cpuAverage();

    const idle = end.idle - start.idle;
    const total = end.total - start.total;

    const cpu = +(100 - (100 * idle / total)).toFixed(1);

    const totalRam = os.totalmem();
    const freeRam = os.freemem();

    const ram = +(((totalRam - freeRam) / totalRam) * 100).toFixed(1);

    return {
        cpu,
        ram,
        totalRam,
        usedRam: totalRam - freeRam
    };
});