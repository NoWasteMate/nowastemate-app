//
//  NotificationService.swift
//  nowastemate-app
//
//  Created by Frederik Dahl Hansen on 14/10/2026.
//

import Foundation
import UserNotifications

//sources: https://www.youtube.com/watch?v=XnnDHDlPwLw
// https://dev.to/sam_programiz/swiftui-user-notifications-341a

struct NotificationService {
    static let shared = NotificationService()
    

    //this prompts to ask for permission
    func requestAuth(){
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]){ success, error in
            if success {
                print("Notifications accepted")
            } else if let error = error {
                print(error.localizedDescription)
            }
        }
    }
    //https://stackoverflow.com/questions/64576286/how-do-i-schedule-a-notification-at-a-specific-time-and-then-repeat-it-every-x
    //https://www.hackingwithswift.com/forums/100-days-of-swiftui/getting-the-difference-between-two-dates-in-swiftui/3070
    //https://developer.apple.com/documentation/foundation/calendar/datecomponents(in:from:)
    func schedule(product: Product, notificationDays: Int, notificationHour: Int){
        //default to false to handle any scenarios where it does not have a value, like our old products
        if product.notifyNearExpiry ?? false {
            
            
            let daysBefore = -(notificationDays)
            
            guard let expiryDate = product.expiryDate,
                  let triggerDate = Calendar.current.date(byAdding: .day, value: daysBefore, to: expiryDate) else { return }
            
            //datecomponents uses the time zone of the device, so in this scenario it effectively becomes 1 day before expiry, at 9am in their calendar timezone
            var component = Calendar.current.dateComponents([.year, .month, .day], from: triggerDate)
            component.hour = notificationHour
            component.minute = 0
            
            //only run if the timing is valid
            //https://www.createwithswift.com/creating-valid-dates-using-the-swift-language/
            if Calendar.current.date(from: component)! > Date.now {
                //checking notification fires as expected with expected dates
                //https://www.codecademy.com/resources/docs/swiftui/notifications
                let content = UNMutableNotificationContent()
                content.title = "Product Expiring"
                content.body = "\(product.name) will expire soon, head to the app to get it used!"
                content.sound = UNNotificationSound.default
                
                let trigger = UNCalendarNotificationTrigger(dateMatching: component, repeats: false)
                
                let request = UNNotificationRequest(identifier: "\(product.id!)-expiry", content: content, trigger: trigger)
                
                UNUserNotificationCenter.current().add(request)
                
            }
            
            
        }
        
        if product.notifyDaily ?? false {
            //https://www.donnywals.com/scheduling-daily-notifications-on-ios-using-calendar-and-datecomponents/
            
            var component = DateComponents()
            //we set up the notification to fire at their preferred hour, daily.
            component.hour = notificationHour
            component.minute = 0

            let trigger = UNCalendarNotificationTrigger(dateMatching: component, repeats: true)
            
            var string: String
            
            if product.productInsight?.insight == .spoiledEarly {
                string = "Head to the app to get it used! Please note that this product has previously spoiled sooner than expected."
            } else if product.productInsight?.insight == .easilyForgotten {
                string = "Head to the app to get it used! Please note that this product has previously been wasted due to being forgotten."
            } else {
                string = "Head to the app to get it used!"
            }
            
            let content = UNMutableNotificationContent()
            content.title = "Daily reminder about \(product.name)"
            content.body = string
            content.sound = UNNotificationSound.default
            
            let request = UNNotificationRequest(identifier: "\(product.id!)-daily", content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request)

            
        }

    }
    
    func cancel(product: Product){
        //https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/removependingnotificationrequests%28withidentifiers:%29
        //cancelling notifications for specific products. This will be applicable both when marking as consumed or wasted.
        //remove any notification that may be there, regardless of whether it is daily or near expiry
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["\(product.id!)-expiry", "\(product.id!)-daily"])
    }
    
}
