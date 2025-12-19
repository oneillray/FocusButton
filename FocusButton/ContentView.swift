//
//  ContentView.swift
//  FocusButton
//
//  Created by Ray O Neill on 17/12/2025.
//

import SwiftUI

struct ContentView: View {
    // Toggle this to true for a fast 5-second "dev" mode, or false for full 45 minutes.
    private let isDevMode: Bool = true
    
    // Base duration for real focus mode (45 minutes in seconds)
    private let realFocusDuration: TimeInterval = 45 * 60
    
    // Effective duration depending on mode
    private var focusDuration: TimeInterval {
        isDevMode ? 5 : realFocusDuration
    }
    
    @State private var isRunning: Bool = false
    @State private var remainingTime: TimeInterval = 45 * 60
    @State private var timer: Timer?
    
    private let notificationId = "focus-complete-notification"
    
    private var formattedTime: String {
        let totalSeconds = max(Int(remainingTime), 0)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    // Visual progress from 0.0–1.0 based on remaining time
    private var progress: CGFloat {
        guard focusDuration > 0 else { return 0 }
        return CGFloat(remainingTime / focusDuration)
    }
    
    // Simple mode concept for future expansion (e.g., standing vs sitting)
    private enum FocusMode {
        case standing
        case sitting
    }
    
    // Change this if you later add UI to switch modes
    private let currentMode: FocusMode = .sitting
    
    private var ringColor: Color {
        switch currentMode {
        case .standing:
            return .red
        case .sitting:
            return .blue
        }
    }
    
    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()
            
            VStack {
                Spacer()
                
                // Combined progress ring + button
                Button(action: toggleTimer) {
                    ZStack {
                        // Background track
                        Circle()
                            .stroke(
                                Color.gray.opacity(0.4),
                                style: StrokeStyle(lineWidth: 10, lineCap: .round)
                            )
                        
                        // Animated progress ring
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(
                                ringColor,
                                style: StrokeStyle(lineWidth: 20, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90)) // start at top
                            .animation(.linear(duration: 1.0), value: progress)
                        
                        // Time label and START/STOP text inside the ring
                        VStack(spacing: 8) {
                            Text(formattedTime)
                                .font(.system(size: 48, weight: .thin, design: .monospaced))
                                .foregroundColor(.white.opacity(0.9))
                            
                            Text(isRunning ? "STOP" : "START")
                                .font(.system(size: 24, weight: .semibold, design: .rounded))
                                .foregroundColor(.white.opacity(0.7))
                                .tracking(1)
                        }
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 40)
                .frame(maxWidth: .infinity)
                .frame(height: UIScreen.main.bounds.height * 0.5)
                
                Spacer()
            }
            .padding(.horizontal, 32)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            remainingTime = focusDuration
            requestNotificationPermission()
        }
    }
    
    // MARK: - Actions
    
    private func toggleTimer() {
        provideHapticFeedback()
        
        if isRunning {
            stopTimer()
        } else {
            startTimer()
        }
    }
    
    private func startTimer() {
        remainingTime = focusDuration
        isRunning = true
        
        // Invalidate any existing timer
        timer?.invalidate()
        
        // Schedule countdown
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if remainingTime > 0 {
                remainingTime -= 1
            } else {
                // Time is up
                timer?.invalidate()
                timer = nil
                isRunning = false
            }
        }
        
        // Schedule local notification for completion
        scheduleCompletionNotification()
    }
    
    private func stopTimer() {
        isRunning = false
        timer?.invalidate()
        timer = nil
        remainingTime = focusDuration
        
        // Cancel all pending notifications related to the focus timer
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [notificationId])
    }
    
    // MARK: - Notifications
    
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
            // We don't need to handle the result here for this simple use case
        }
    }
    
    private func scheduleCompletionNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Focus complete!"
        content.body = "Time to stand up and stretch."
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: focusDuration, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: notificationId,
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
    
    // MARK: - Haptics
    
    private func provideHapticFeedback() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()
    }
}

#Preview {
    ContentView()
}
